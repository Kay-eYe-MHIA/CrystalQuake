-- Creates the RemoteEvents the client talks to. The client waits for the
-- "Remotes" folder in ReplicatedStorage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local function make(name: string): RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	return remote
end

local Remotes = {
	Action = make("Action"), -- client -> server: (actionName, ...)
	State = make("State"), -- server -> client: full player data
	Notify = make("Notify"), -- server -> client: (text, kind?)
	Shockwave = make("Shockwave"), -- server -> all clients: (position, radius)
	OpenPanel = make("OpenPanel"), -- server -> client: show a hub building's panel ("Shop" / "Research")
}

folder.Parent = ReplicatedStorage

return Remotes
