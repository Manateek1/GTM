local Riding = require(script.Parent.Riding)
local Dashboard = require(script.Parent.Dashboard)

task.spawn(Riding.start)
task.spawn(require(script.Parent.HarborLife).start)
Dashboard.start()
