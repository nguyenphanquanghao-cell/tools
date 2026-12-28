local run_service = game:GetService("RunService")

if not game:IsLoaded() then
    game.Loaded:Wait()
end

while true do
    run_service:Set3dRenderingEnabled(true)
    run_service.RenderStepped:Wait()
    run_service.RenderStepped:Wait()
    run_service:Set3dRenderingEnabled(false)
    task.wait(1)
end
