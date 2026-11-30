local Signals = { Offense = Instance.new("BindableEvent"), Reward = Instance.new("BindableEvent") }

function Signals.crime(player, reason)
	Signals.Offense:Fire(player, reason)
end

function Signals.award(player, credits, xp, taskId, seconds)
	Signals.Reward:Fire(player, credits, xp, taskId, seconds)
end

return Signals
