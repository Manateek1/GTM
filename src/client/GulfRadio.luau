local SoundService = game:GetService("SoundService")
local Radio = { station = 0, caption = "", Changed = Instance.new("BindableEvent") }
Radio.names = { "KJET 98.7 • Coast FM", "KSLT 740 • Island Talk" }
local songs = {
	{ id = 1839965003, title = "Texas", label = "Juice Music" },
	{ id = 1836451352, title = "Deep South Blues", label = "Steve Gray" },
	{ id = 9044514023, title = "Western Canyon", label = "Cézame" },
}
local voices = {
	"You're tuned to Island Talk. City Hall has named the pothole on Strand Avenue a protected wetland. Repairs are now illegal.",
	"The ferry is running exactly on time, according to the clock at the ferry office, which has stopped.",
	"Our Seawall parking correspondent reports thirty empty spaces. Unfortunately they're all for boats.",
	"From the port desk: if your souvenir shirt arrived before you did, thank a longshore worker.",
	"Tonight at Pleasure Pier: a battle of the bands. First prize is a paid gig. Second prize is two gigs for exposure.",
	"This is K Salt. The fog is lifting, the rent is rising, and the pelicans have voted to abstain.",
}
local music = Instance.new("Sound")
music.Name, music.Volume, music.Parent = "GTM Coast FM", 0.22, SoundService
local speech = Instance.new("AudioTextToSpeech")
speech.Name, speech.VoiceId, speech.Volume, speech.Parent = "GTM Island Talk", "1", 0.65, SoundService
local out = Instance.new("AudioDeviceOutput")
out.Parent = SoundService
local wire = Instance.new("Wire")
wire.SourceInstance, wire.TargetInstance, wire.Parent = speech, out, speech
local version = 0
local function title(s)
	Radio.caption = s
	Radio.Changed:Fire()
end
function Radio.tune(index)
	version += 1
	local current = version
	music:Stop()
	speech:Pause()
	speech.TimePosition = 0
	Radio.station = index
	title(if index == 0 then "Radio off" else Radio.names[index])
	if index == 0 then
		return
	end
	task.spawn(function()
		local track = 0
		while version == current do
			track = track + 1
			if index == 1 then
				local song = songs[(track - 1) % #songs + 1]
				music.SoundId = "rbxassetid://" .. song.id
				title(song.title .. "   /   " .. song.label)
				music:Play()
				local started = os.clock()
				repeat
					task.wait(0.4)
				until version ~= current or music.IsLoaded or os.clock() - started > 9
				while music.IsPlaying and version == current and os.clock() - started < 200 do
					task.wait(0.5)
				end
			else
				local line = voices[(track - 1) % #voices + 1]
				title(line)
				speech.Text = line
				speech.TimePosition = 0
				pcall(function()
					speech:Play()
				end)
				for _ = 1, 38 do
					if current ~= version then
						return
					end
					task.wait(0.5)
				end
			end
		end
	end)
end
return Radio
