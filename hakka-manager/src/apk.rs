use flate2::{read::DeflateDecoder, write::DeflateEncoder, Compression, Crc};
use p256::ecdsa::{signature::Signer, DerSignature, SigningKey};
use p256::pkcs8::{DecodePrivateKey, EncodePrivateKey, EncodePublicKey, SubjectPublicKeyInfoRef};
use sha2::{Digest, Sha256};
use std::{error::Error, fs, io::Read, io::Write, path::Path, str::FromStr, time::Duration};
use x509_cert::builder::{Builder, CertificateBuilder, Profile};
use x509_cert::der::{Decode, Encode};
use x509_cert::{name::Name, serial_number::SerialNumber, spki::SubjectPublicKeyInfoOwned, time::Validity};

pub type Outcome<T> = Result<T, Box<dyn Error + Send + Sync>>;

pub struct Identity {
    key: SigningKey,
    cert: Vec<u8>,
}

impl Identity {
    pub fn load(folder: &Path) -> Outcome<Self> {
        let key_path = folder.join("key.der");
        let cert_path = folder.join("cert.der");
        if key_path.exists() && cert_path.exists() {
            let key = SigningKey::from_pkcs8_der(&fs::read(key_path)?)?;
            return Ok(Self { key, cert: fs::read(cert_path)? });
        }
        fs::create_dir_all(folder)?;
        let mut seed = [0u8; 32];
        let key = loop {
            fill_random(&mut seed)?;
            if let Ok(key) = SigningKey::from_slice(&seed) {
                break key;
            }
        };
        let public = key.verifying_key().to_public_key_der()?;
        let info = SubjectPublicKeyInfoRef::from_der(public.as_bytes())?;
        let builder = CertificateBuilder::new(
            Profile::Root,
            SerialNumber::from(1u32),
            Validity::from_now(Duration::from_secs(30 * 365 * 86400))?,
            Name::from_str("CN=Hakka Manager")?,
            SubjectPublicKeyInfoOwned::from_der(&info.to_der()?)?,
            &key,
        )?;
        let cert = builder.build::<DerSignature>()?.to_der()?;
        fs::write(&cert_path, &cert)?;
        fs::write(&key_path, key.to_pkcs8_der()?.as_bytes())?;
        Ok(Self { key, cert })
    }
}

fn fill_random(target: &mut [u8]) -> Outcome<()> {
    #[cfg(unix)]
    fs::File::open("/dev/urandom")?.read_exact(target)?;
    #[cfg(not(unix))]
    {
        use p256::elliptic_curve::rand_core::{OsRng, RngCore};
        OsRng.fill_bytes(target);
    }
    Ok(())
}

fn read_u16(data: &[u8], at: usize) -> Outcome<usize> {
    let part = data.get(at..at + 2).ok_or("damaged apk")?;
    Ok(u16::from_le_bytes(part.try_into()?) as usize)
}

fn read_u32(data: &[u8], at: usize) -> Outcome<usize> {
    let part = data.get(at..at + 4).ok_or("damaged apk")?;
    Ok(u32::from_le_bytes(part.try_into()?) as usize)
}

fn write_u32(data: &mut [u8], at: usize, value: usize) -> Outcome<()> {
    let part = data.get_mut(at..at + 4).ok_or("damaged apk")?;
    part.copy_from_slice(&(value as u32).to_le_bytes());
    Ok(())
}

fn join(parts: &[&[u8]]) -> Vec<u8> {
    let size: usize = parts.iter().map(|part| part.len()).sum();
    let mut out = (size as u32).to_le_bytes().to_vec();
    parts.iter().for_each(|part| out.extend_from_slice(part));
    out
}

struct Archive {
    entries_end: usize,
    records: Vec<(String, usize, usize)>,
}

fn open(data: &[u8]) -> Outcome<Archive> {
    let tail = data.windows(4).rposition(|part| part == b"PK\x05\x06").ok_or("not an apk")?;
    let count = read_u16(data, tail + 10)?;
    let start = read_u32(data, tail + 16)?;
    let mut entries_end = start;
    if start >= 32 && data.get(start - 16..start) == Some(b"APK Sig Block 42") {
        entries_end = start.checked_sub(read_u32(data, start - 24)? + 8).ok_or("damaged apk")?;
    }
    let mut records = Vec::with_capacity(count);
    let mut at = start;
    for _ in 0..count {
        let name_size = read_u16(data, at + 28)?;
        let end = at + 46 + name_size + read_u16(data, at + 30)? + read_u16(data, at + 32)?;
        let name = data.get(at + 46..at + 46 + name_size).ok_or("damaged apk")?;
        records.push((String::from_utf8_lossy(name).into_owned(), at, end));
        at = end;
    }
    data.get(..at).ok_or("damaged apk")?;
    Ok(Archive { entries_end, records })
}

pub fn extract(data: &[u8], wanted: &str) -> Outcome<Vec<u8>> {
    let archive = open(data)?;
    let (_, record, _) = archive.records.iter().find(|(name, ..)| name == wanted).ok_or("file missing in apk")?;
    let method = read_u16(data, record + 10)?;
    let packed = read_u32(data, record + 20)?;
    let local = read_u32(data, record + 42)?;
    let start = local + 30 + read_u16(data, local + 26)? + read_u16(data, local + 28)?;
    let body = data.get(start..start + packed).ok_or("damaged apk")?;
    if method == 0 {
        return Ok(body.to_vec());
    }
    let mut out = Vec::new();
    DeflateDecoder::new(body).read_to_end(&mut out)?;
    Ok(out)
}

pub fn rebuild(data: &[u8], files: &[(String, Vec<u8>)], identity: &Identity) -> Outcome<Vec<u8>> {
    let archive = open(data)?;
    let mut body = Vec::with_capacity(data.len() + (1 << 16));
    body.extend_from_slice(&data[..archive.entries_end]);
    let mut directory = Vec::new();
    let mut count = files.len();
    for (name, start, end) in &archive.records {
        if !files.iter().any(|(added, _)| added == name) {
            directory.extend_from_slice(&data[*start..*end]);
            count += 1;
        }
    }
    for (name, content) in files {
        let mut encoder = DeflateEncoder::new(Vec::new(), Compression::best());
        encoder.write_all(content)?;
        let packed = encoder.finish()?;
        let mut crc = Crc::new();
        crc.update(content);
        let mut shared = Vec::new();
        for value in [20u16, 0x800, 8, 0, 0x21] {
            shared.extend(value.to_le_bytes());
        }
        for value in [crc.sum(), packed.len() as u32, content.len() as u32, name.len() as u32] {
            shared.extend(value.to_le_bytes());
        }
        let offset = body.len() as u32;
        body.extend(b"PK\x03\x04");
        body.extend(&shared);
        body.extend(name.as_bytes());
        body.extend(packed);
        directory.extend(b"PK\x01\x02\x14\x00");
        directory.extend(&shared);
        directory.extend([0u8; 10]);
        directory.extend(offset.to_le_bytes());
        directory.extend(name.as_bytes());
    }
    let mut tail = b"PK\x05\x06\0\0\0\0".to_vec();
    tail.extend((count as u16).to_le_bytes());
    tail.extend((count as u16).to_le_bytes());
    tail.extend((directory.len() as u32).to_le_bytes());
    tail.extend((body.len() as u32).to_le_bytes());
    tail.extend([0u8; 2]);
    let block = sign(&[&body, &directory, &tail], identity)?;
    let start = body.len() + block.len();
    write_u32(&mut tail, 16, start)?;
    body.extend(block);
    body.extend(directory);
    body.extend(tail);
    Ok(body)
}

fn sign(sections: &[&[u8]], identity: &Identity) -> Outcome<Vec<u8>> {
    let mut digests = Vec::new();
    let mut count = 0u32;
    for chunk in sections.iter().flat_map(|section| section.chunks(1 << 20)) {
        let mut hash = Sha256::new();
        hash.update([0xa5]);
        hash.update((chunk.len() as u32).to_le_bytes());
        hash.update(chunk);
        digests.extend(hash.finalize());
        count += 1;
    }
    let mut hash = Sha256::new();
    hash.update([0x5a]);
    hash.update(count.to_le_bytes());
    hash.update(&digests);
    let algorithm = 0x0201u32.to_le_bytes();
    let digest = join(&[&join(&[&algorithm, &join(&[&hash.finalize()])])]);
    let signed = [digest, join(&[&join(&[&identity.cert])]), join(&[])].concat();
    let signature: DerSignature = identity.key.sign(&signed);
    let signatures = join(&[&join(&[&algorithm, &join(&[signature.as_bytes()])])]);
    let public = identity.key.verifying_key().to_public_key_der()?;
    let signer = join(&[&join(&[&signed]), &signatures, &join(&[public.as_bytes()])]);
    let value = join(&[&signer]);
    let size = (value.len() + 4 + 8 + 24) as u64;
    let mut block = size.to_le_bytes().to_vec();
    block.extend((value.len() as u64 + 4).to_le_bytes());
    block.extend(0x7109871au32.to_le_bytes());
    block.extend(value);
    block.extend(size.to_le_bytes());
    block.extend(b"APK Sig Block 42");
    Ok(block)
}

struct Attribute {
    tag: String,
    name: String,
    id: usize,
    at: usize,
    value: String,
}

fn read_strings(pool: &[u8]) -> Outcome<Vec<String>> {
    let count = read_u32(pool, 8)?;
    let wide = read_u32(pool, 16)? & 0x100 == 0;
    let base = read_u32(pool, 20)?;
    let mut strings = Vec::new();
    for index in 0..count {
        let mut at = base + read_u32(pool, 28 + index * 4)?;
        if wide {
            let mut size = read_u16(pool, at)?;
            at += 2;
            if size & 0x8000 != 0 {
                size = (size & 0x7fff) << 16 | read_u16(pool, at)?;
                at += 2;
            }
            let part = pool.get(at..at + size * 2).ok_or("damaged manifest")?;
            let units: Vec<u16> = part.chunks_exact(2).map(|unit| u16::from_le_bytes([unit[0], unit[1]])).collect();
            strings.push(String::from_utf16_lossy(&units));
        } else {
            at += if read_u16(pool, at)? & 0x80 != 0 { 2 } else { 1 };
            let mut size = read_u16(pool, at)? & 0xff;
            at += 1;
            if size & 0x80 != 0 {
                size = (size & 0x7f) << 8 | read_u16(pool, at)? & 0xff;
                at += 1;
            }
            let part = pool.get(at..at + size).ok_or("damaged manifest")?;
            strings.push(String::from_utf8_lossy(part).into_owned());
        }
    }
    Ok(strings)
}

fn write_strings(strings: &[String]) -> Vec<u8> {
    let mut offsets = Vec::new();
    let mut text = Vec::new();
    for string in strings {
        offsets.extend((text.len() as u32).to_le_bytes());
        let units: Vec<u16> = string.encode_utf16().collect();
        if units.len() > 0x7fff {
            text.extend(((units.len() >> 16) as u16 | 0x8000).to_le_bytes());
        }
        text.extend((units.len() as u16).to_le_bytes());
        units.iter().for_each(|unit| text.extend(unit.to_le_bytes()));
        text.extend([0, 0]);
    }
    text.resize(text.len().next_multiple_of(4), 0);
    let base = 28 + offsets.len();
    let mut pool = vec![1, 0, 28, 0];
    for value in [base + text.len(), strings.len(), 0, 0, base, 0] {
        pool.extend((value as u32).to_le_bytes());
    }
    pool.extend(offsets);
    pool.extend(text);
    pool
}

fn read_attributes(tree: &[u8], strings: &[String]) -> Outcome<Vec<Attribute>> {
    let text = |index: usize| strings.get(index).cloned().unwrap_or_default();
    let mut ids = Vec::new();
    let mut attributes = Vec::new();
    let mut at = 0;
    while at < tree.len() {
        let size = read_u32(tree, at + 4)?;
        if size < 8 {
            return Err("damaged manifest".into());
        }
        match read_u16(tree, at)? {
            0x0180 => {
                for index in 0..(size - 8) / 4 {
                    ids.push(read_u32(tree, at + 8 + index * 4)?);
                }
            }
            0x0102 => {
                let tag = text(read_u32(tree, at + 20)?);
                let first = at + 16 + read_u16(tree, at + 24)?;
                let step = read_u16(tree, at + 26)?;
                for index in 0..read_u16(tree, at + 28)? {
                    let at = first + index * step;
                    let name = read_u32(tree, at + 4)?;
                    let value = if tree.get(at + 15) == Some(&3) { read_u32(tree, at + 16)? } else { usize::MAX };
                    let id = ids.get(name).copied().unwrap_or(0);
                    attributes.push(Attribute { tag: tag.clone(), name: text(name), id, at, value: text(value) });
                }
            }
            _ => {}
        }
        at += size;
    }
    Ok(attributes)
}

pub fn package_name(manifest: &[u8]) -> Outcome<String> {
    let end = 8 + read_u32(manifest, 12)?;
    let strings = read_strings(manifest.get(8..end).ok_or("damaged manifest")?)?;
    let attributes = read_attributes(&manifest[end..], &strings)?;
    let found = attributes.into_iter().find(|item| item.tag == "manifest" && item.name == "package");
    Ok(found.ok_or("package missing in manifest")?.value)
}

pub fn rename(manifest: &[u8], package: &str, label: &str) -> Outcome<Vec<u8>> {
    let old = package_name(manifest)?;
    let end = 8 + read_u32(manifest, 12)?;
    let mut strings = read_strings(&manifest[8..end])?;
    let mut tree = manifest[end..].to_vec();
    let attributes = read_attributes(&tree, &strings)?;
    let swap = |value: &str| match value.strip_prefix(&old) {
        Some(rest) if rest.is_empty() || rest.starts_with('.') => format!("{package}{rest}"),
        _ => format!("{package}.{value}"),
    };
    let declared: Vec<&str> = attributes
        .iter()
        .filter(|item| item.tag == "permission" && item.id == 0x01010003)
        .map(|item| item.value.as_str())
        .collect();
    for item in &attributes {
        if item.id == 0x010104f6 {
            write_u32(&mut tree, item.at + 16, u32::MAX as usize)?;
            continue;
        }
        let value = item.value.as_str();
        let changed = match (item.tag.as_str(), item.id) {
            ("manifest", 0) if item.name == "package" => package.to_string(),
            ("application" | "activity" | "activity-alias", 0x01010001) => label.to_string(),
            ("provider", 0x01010018) if value.is_empty() => format!("{package}.provider{}", item.at),
            ("provider", 0x01010018) => value.split(';').map(swap).collect::<Vec<_>>().join(";"),
            ("permission" | "uses-permission", 0x01010003) | (_, 0x01010006..=0x01010008) if declared.contains(&value) => {
                swap(value)
            }
            (_, 0x01010012) if value.starts_with(&old) => swap(value),
            (_, 0x01010003 | 0x01010202) if value.starts_with('.') => format!("{old}{value}"),
            ("application" | "activity" | "activity-alias" | "service" | "receiver" | "provider", 0x01010003 | 0x01010202)
                if !value.is_empty() && !value.contains('.') =>
            {
                format!("{old}.{value}")
            }
            _ => continue,
        };
        write_u32(&mut tree, item.at + 8, strings.len())?;
        tree[item.at + 15] = 3;
        write_u32(&mut tree, item.at + 16, strings.len())?;
        strings.push(changed);
    }
    let pool = write_strings(&strings);
    let mut out = vec![3, 0, 8, 0];
    out.extend(((8 + pool.len() + tree.len()) as u32).to_le_bytes());
    out.extend(pool);
    out.extend(tree);
    Ok(out)
}
