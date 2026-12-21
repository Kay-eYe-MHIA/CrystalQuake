-- Server entry point.

local Hub = require(script.Hub)
local DataService = require(script.DataService)
local Training = require(script.Training)
local Stomping = require(script.Stomping)
local Actions = require(script.Actions)

Hub.build()
Stomping.start()
Actions.start()
Training.start()
DataService.start()
