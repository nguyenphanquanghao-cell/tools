local players = game:GetService("Players")

while not players.LocalPlayer do
    task.wait()
end

if string.lower(players.LocalPlayer.Name) ~= "account_name" then
    return
end

