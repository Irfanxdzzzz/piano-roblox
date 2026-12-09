--!strict
--[[
	Main.server.luau
	Server entry point: builds the world. (The grand piano was removed.)
]]

local WorldGenerator = require(script.Parent:WaitForChild("WorldGenerator"))
WorldGenerator.generate()
