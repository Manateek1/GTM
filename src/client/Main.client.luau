local Riding = require(script.Parent.Riding)
local Dashboard = require(script.Parent.Dashboard)

task.spawn(Riding.start)
Dashboard.start()
