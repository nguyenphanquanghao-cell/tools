use crate::apk::Outcome;
use jni::objects::{GlobalRef, JByteBuffer, JObject, JObjectArray, JString, JValue};
use jni::JNIEnv;

const NAME: &str = "Ljava/lang/String;";
const BITMAP: &str = "Landroid/graphics/Bitmap;";

#[derive(Clone, Copy, PartialEq)]
pub struct Shape {
    pub width: i32,
    pub height: i32,
    pub density: i32,
}

pub struct Screen {
    pub id: String,
    pub shape: Shape,
    display: GlobalRef,
    reader: GlobalRef,
}

pub fn context(env: &mut JNIEnv) -> Outcome<GlobalRef> {
    env.call_static_method("android/os/Looper", "prepareMainLooper", "()V", &[])?;
    let thread = "android/app/ActivityThread";
    let main = env.call_static_method(thread, "systemMain", format!("()L{thread};"), &[])?.l()?;
    let context = env.call_method(main, "getSystemContext", "()Landroid/app/ContextImpl;", &[])?.l()?;
    Ok(env.new_global_ref(context)?)
}

fn as_system<T>(work: impl FnOnce() -> T) -> T {
    extern "C" {
        fn seteuid(user: u32) -> i32;
    }
    unsafe { seteuid(1000) };
    let result = work();
    unsafe { seteuid(0) };
    result
}

fn reader<'a>(env: &mut JNIEnv<'a>, shape: Shape) -> Outcome<(GlobalRef, JObject<'a>)> {
    let kind = "android/media/ImageReader";
    let args = [shape.width, shape.height, 1, 2].map(JValue::Int);
    let reader = env.call_static_method(kind, "newInstance", format!("(IIII)L{kind};"), &args)?.l()?;
    let surface = env.call_method(&reader, "getSurface", "()Landroid/view/Surface;", &[])?.l()?;
    Ok((env.new_global_ref(reader)?, surface))
}

impl Screen {
    pub fn new(env: &mut JNIEnv, context: &GlobalRef, level: u32, name: &str, shape: Shape) -> Outcome<Self> {
        let (reader, surface) = reader(env, shape)?;
        let service = JObject::from(env.new_string("display")?);
        let service = [JValue::Object(&service)];
        let manager = env.call_method(context, "getSystemService", format!("({NAME})Ljava/lang/Object;"), &service)?;
        let manager = manager.l()?;
        let name = JObject::from(env.new_string(name)?);
        let extra = [(30, 1 << 10), (33, 1 << 11 | 1 << 12), (34, 1 << 14)];
        let base = if level < 28 { 1 | 1 << 3 | 1 << 8 } else { 1 | 1 << 3 };
        let flags = extra.iter().filter(|(from, _)| level >= *from).fold(base, |all, (_, flag)| all | flag);
        let args = [
            JValue::Object(&name),
            JValue::Int(shape.width),
            JValue::Int(shape.height),
            JValue::Int(shape.density),
            JValue::Object(&surface),
            JValue::Int(flags),
        ];
        let kind = format!("({NAME}IIILandroid/view/Surface;I)Landroid/hardware/display/VirtualDisplay;");
        let display = as_system(|| env.call_method(manager, "createVirtualDisplay", kind, &args))?.l()?;
        let details = env.call_method(&display, "getDisplay", "()Landroid/view/Display;", &[])?.l()?;
        let id = env.call_method(details, "getDisplayId", "()I", &[])?.i()?.to_string();
        Ok(Self { id, shape, display: env.new_global_ref(display)?, reader })
    }

    pub fn reshape(&mut self, env: &mut JNIEnv, shape: Shape) -> Outcome<()> {
        let (reader, surface) = reader(env, shape)?;
        let args = [shape.width, shape.height, shape.density].map(JValue::Int);
        env.call_method(&self.display, "resize", "(III)V", &args)?;
        env.call_method(&self.display, "setSurface", "(Landroid/view/Surface;)V", &[JValue::Object(&surface)])?;
        env.call_method(&self.reader, "close", "()V", &[])?;
        self.reader = reader;
        self.shape = shape;
        Ok(())
    }

    pub fn close(self, env: &mut JNIEnv) -> Outcome<()> {
        env.call_method(&self.display, "release", "()V", &[])?;
        env.call_method(&self.reader, "close", "()V", &[])?;
        Ok(())
    }

    pub fn picture(&self, env: &mut JNIEnv) -> Outcome<Option<String>> {
        let image = env.call_method(&self.reader, "acquireLatestImage", "()Landroid/media/Image;", &[])?.l()?;
        if image.is_null() {
            return Ok(None);
        }
        let result = self.encode(env, &image);
        if result.is_err() {
            let _ = env.exception_clear();
        }
        env.call_method(&image, "close", "()V", &[])?;
        result.map(Some)
    }

    fn encode(&self, env: &mut JNIEnv, image: &JObject) -> Outcome<String> {
        let planes = env.call_method(image, "getPlanes", "()[Landroid/media/Image$Plane;", &[])?.l()?;
        let plane = env.get_object_array_element(JObjectArray::from(planes), 0)?;
        let buffer = env.call_method(&plane, "getBuffer", "()Ljava/nio/ByteBuffer;", &[])?.l()?;
        let stride = env.call_method(&plane, "getRowStride", "()I", &[])?.i()? as usize;
        let buffer = JByteBuffer::from(buffer);
        let source = env.get_direct_buffer_address(&buffer)?;
        let length = env.get_direct_buffer_capacity(&buffer)?;
        let source = unsafe { std::slice::from_raw_parts(source, length) };

        let step = (self.shape.width.max(self.shape.height) as usize / 480).max(1);
        let (width, height) = (self.shape.width as usize / step, self.shape.height as usize / step);
        let mut pixels = Vec::with_capacity(width * height);
        for row in 0..height {
            for column in 0..width {
                let at = row * step * stride + column * step * 4;
                let pixel = source.get(at..at + 3).ok_or("short picture")?;
                pixels.push(i32::from_be_bytes([255, pixel[0], pixel[1], pixel[2]]));
            }
        }
        let colors = env.new_int_array(pixels.len() as i32)?;
        env.set_int_array_region(&colors, 0, &pixels)?;
        let config = "android/graphics/Bitmap$Config";
        let config = env.get_static_field(config, "ARGB_8888", format!("L{config};"))?.l()?;
        let args = [
            JValue::Object(&colors),
            JValue::Int(width as i32),
            JValue::Int(height as i32),
            JValue::Object(&config),
        ];
        let kind = format!("([IIILandroid/graphics/Bitmap$Config;){BITMAP}");
        let bitmap = env.call_static_method("android/graphics/Bitmap", "createBitmap", kind, &args)?.l()?;
        let format = "android/graphics/Bitmap$CompressFormat";
        let format = env.get_static_field(format, "JPEG", format!("L{format};"))?.l()?;
        let output = env.new_object("java/io/ByteArrayOutputStream", "()V", &[])?;
        let args = [JValue::Object(&format), JValue::Int(70), JValue::Object(&output)];
        let kind = "(Landroid/graphics/Bitmap$CompressFormat;ILjava/io/OutputStream;)Z";
        env.call_method(&bitmap, "compress", kind, &args)?;
        env.call_method(&bitmap, "recycle", "()V", &[])?;
        let bytes = env.call_method(&output, "toByteArray", "()[B", &[])?.l()?;
        let args = [JValue::Object(&bytes), JValue::Int(2)];
        let text = env.call_static_method("android/util/Base64", "encodeToString", format!("([BI){NAME}"), &args)?.l()?;
        Ok(env.get_string(&JString::from(text))?.into())
    }
}
