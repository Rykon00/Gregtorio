--- Fork: victory (roadmap phase 5b, see prototypes/135-fork-endgame.lua)
--- Researching the first level of the technology `victory` wins the game. The game goes on
--- (can_continue), and the further levels of the infinite technology stay plain research.
local fork_victory = {}

function fork_victory.on_research_finished(event)
	local research = event.research
	if not (research and research.valid and research.name == "victory") then return end
	if storage.fork_victory_declared then return end
	storage.fork_victory_declared = true
	--- (issue #882: freeplay's text for Space Age praises an interstellar space platform)
	game.set_win_ending_info{
		image_path = "__base__/script/freeplay/victory.png",
		title = { "gui-game-finished.victory" },
		message = { "fork-victory.message" },
		bullet_points = { { "fork-victory.max" }, { "fork-victory.levels" } },
		final_message = { "fork-victory.final" },
	}
	game.set_game_state{
		game_finished = true,
		player_won = true,
		can_continue = true,
		victorious_force = research.force,
	}
end

return fork_victory
