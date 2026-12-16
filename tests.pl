% tests.pl: one fact per test board.
% Usage:  ?- consult('baba_base.pl'), consult('tests.pl'), run_tests.

board(rules,
  [[[baba/t],[is/t],[you/t]],			% BABA IS YOU
   [[skull/t],[is/t],[defeat/t]],		% SKULL IS DEFEAT
   [[water/t],[is/t],[sink/t]],			% WATER IS SINK
   [[flag/t],[is/t],[win/t]],			% FLAG IS WIN
   [[empty/o],[baba/o,flag/o],[empty/o]]]).	% Baba on the flag

board(apart,
  [[[baba/t],[is/t],[you/t]],
   [[flag/t],[is/t],[win/t]],
   [[baba/o],[empty/o],[flag/o]]]).

board(no_win,
  [[[baba/t],[is/t],[you/t]],
   [[baba/o,flag/o],[empty/o],[empty/o]]]).

board(no_you,
  [[[baba/o]]]).

board(you_gone,
  [[[baba/t],[is/t],[you/t]],
   [[rock/o],[flag/o],[empty/o]]]).

board(two_sink,
  [[[water/t],[is/t],[sink/t]],
   [[water/o,water/o],[empty/o],[empty/o]]]).

% t(+Goal, +Label): Goal must succeed
t(G, L):-
	( catch(G, _, fail) -> format("ok    ~w~n", [L])
	; format("FAIL  ~w~n", [L]) ).
% f(+Goal, +Label): Goal must fail
f(G, L):-
	( \+ catch(G, _, fail) -> format("ok    ~w~n", [L])
	; format("FAIL  ~w~n", [L]) ).

run_tests:-
	board(rules, R), update_properties(R),
	t(game_won(R), 'won: baba on flag'),
	f(game_lost(R), 'not lost: baba exists'),
	t((handle_defeat([baba/o,skull/o], C1), C1 == [skull/o]), 'defeat: baba dies, skull stays'),
	t((handle_defeat([skull/o,baba/o,rock/o], C2), C2 == [skull/o,rock/o]), 'defeat: other pieces stay'),
	t((handle_defeat([baba/o,rock/o], C3), C3 == [baba/o,rock/o]), 'defeat: no defeat object, unchanged'),
	t((handle_defeat([skull/o], C4), C4 == [skull/o]), 'defeat: skull alone'),
	t((handle_sink([water/o,rock/o], C5), C5 == [empty/o]), 'sink: rock sinks, water too'),
	t((handle_sink([water/o], C6), C6 == [water/o]), 'sink: water alone stays'),
	t((handle_sink([rock/o,baba/o], C7), C7 == [rock/o,baba/o]), 'sink: no sink object, unchanged'),
	t((handle_sink([water/o,rock/t], C8), C8 == [empty/o]), 'sink: text pushed onto sink'),
	board(two_sink, TS), update_properties(TS),
	t((handle_sink([water/o,water/o], C9), C9 == [empty/o]), 'sink: two sink objects'),
	board(apart, A), update_properties(A),
	f(game_won(A), 'not won: baba and flag in different cells'),
	f(game_lost(A), 'not lost: apart board'),
	board(no_win, NW), update_properties(NW),
	f(game_won(NW), 'not won: no WIN property'),
	board(no_you, NY), update_properties(NY),
	t(game_lost(NY), 'lost: no YOU rule'),
	f(game_won(NY), 'not won: no YOU rule'),
	board(you_gone, YG), update_properties(YG),
	t(game_lost(YG), 'lost: YOU rule but no such object'),
	board(rules, R2), update_properties(R2),
	f(handle_sink([water/o,rock/o], [water/o,rock/o]), 'sink: wrong output is rejected'),
	f(handle_defeat([baba/o,skull/o], [baba/o,skull/o]), 'defeat: wrong output is rejected'),
	retractall(property(you, _)),
	t((handle_defeat([baba/o,skull/o], C10), C10 == [baba/o,skull/o]), 'defeat: no property(you) fact, unchanged').
