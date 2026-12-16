:- use_module(library(lists)).
:- use_module(library(clpfd)).
:- consult('baba_levels.pl').

:- dynamic property/2, changes/1.

%!  property(+Property, ?ListOfBlocks)
%
% Lists block types that hold a property
%
% @param ?Property  the atom corresponding to the property
% @param ?ListOfBlocks  list with block types that have the property

%!  changes(?ListOfChanges)
%
% Lists changes to be made to the board (e.g., lava is rock)
%
% @param ?ListOfChanges  Changes as pairs, in the format lava/o-rock/o


% Game entry point
start:-
	write('Welcome to the Prolog version of Baba Is You'), nl, nl,
	write('Choose board (1-13): '),
	read(BoardNumber), skip_line,
	board(BoardNumber, Board),
	update_properties(Board),
	game_loop([Board]).


% Handles the game main loop logic
game_loop([Board|_]):-
	print_board(Board),
	game_won(Board),
	!,
	display_win.
game_loop([Board|_]):-
	game_lost(Board),
	!,
	display_lost.
game_loop(Boards):-
	write('Move (wasd to Move, u to Undo): '),
	read_dir(Dir),
	make_full_move(Boards, Dir, NewBoards),
	game_loop(NewBoards).

% make_full_move(+Board, +Dir, -NewBoard)
% makes a move (if possible), updates the board and game state
% This predicate will be tested with the corrector
make_full_move([Board], u, [Board]):- !.
make_full_move([_, Last|Previous], u, [Last|Previous]):- !,
	update_properties(Last).
make_full_move([Board|History], Dir, [NewBoard,Board|History]):-
	move(Board, Dir, MovedBoard),
	update_properties(MovedBoard),
	change_board(MovedBoard, ChangedBoard),
	handle_overlaps(ChangedBoard, NewBoard).

% Handle interactions between pieces on same location
handle_overlaps(Board, NewBoard):-
	maplist(handle_overlap_line, Board, NewBoard).
handle_overlap_line(Line, NewLine):-
	maplist(handle_overlap_cell, Line, NewLine).
handle_overlap_cell(Cell, NewCell):-
	handle_sink(Cell, NewCell1),
	handle_defeat(NewCell1, NewCell).

% has_prop(+Prop, +Cell)
% Cell holds an object (X/o) whose name has the property Prop
has_prop(Prop, Cell):-
	property(Prop, Names),
	member(Name/o, Cell),
	memberchk(Name, Names), !.

% is_you(+Names, +Piece)
% Piece is an object whose name is in Names
is_you(Names, Name/o):- memberchk(Name, Names).

% handle_defeat(+Cell, -NewCell)
% DEFEAT - check if a You entered a Defeat cell and handle that
% This predicate will be tested with the corrector
handle_defeat(Cell, NewCell):-
	(   has_prop(defeat, Cell)
	->  (   property(you, Names) -> true ; Names = [] ),
	    exclude(is_you(Names), Cell, Rest),
	    (   Rest == [] -> NewCell = [empty/o] ; NewCell = Rest )
	;   NewCell = Cell
	).

% handle_sink(+Cell, -NewCell)
% SINK - check if something entered a sink cell and handle that
% This predicate will be tested with the corrector
handle_sink(Cell, NewCell):-
	(   Cell = [_, _|_], has_prop(sink, Cell)
	->  NewCell = [empty/o]
	;   NewCell = Cell
	).


% game_won(+Board)
% Check if the player won the game
%    The player wins if a You object is on the same cell as a Win object
% This predicate will be tested with the corrector
game_won(Board):-
	member(Line, Board),
	member(Cell, Line),
	has_prop(you, Cell),
	has_prop(win, Cell), !.


% game_lost(+Board)
% Check if the player lost the game
%     The player looses if there is no object of type You
%       or if there are no objects of type You on the Board
% This predicate will be tested with the corrector
game_lost(Board):-
	\+ ( member(Line, Board),
	     member(Cell, Line),
	     has_prop(you, Cell) ).



% Move the player (wasd)
% All other directions are converted to a 'd' move
move(BoardIn, a, BoardOut):-
	maplist(reverse, BoardIn, Temp),
	move(Temp, d, Temp2),
	maplist(reverse, Temp2, BoardOut).
move(BoardIn, s, BoardOut):-
	transpose(BoardIn, Temp),
	move(Temp, d, Temp2),
	transpose(Temp2, BoardOut).
move(BoardIn, w, BoardOut):-
	transpose(BoardIn, Temp),
	maplist(reverse, Temp, Temp2),
	move(Temp2, d, Temp3),
	maplist(reverse, Temp3, Temp4),
	transpose(Temp4, BoardOut).
move(BoardIn, d, BoardOut):-
	maplist(move, BoardIn, BoardOut).

% Can move You pieces (if they are not Stoppable)
move([], []).
move([H|L], [NH|NL]):-
	property(you, You),
	property(stop, Stop),
	delete_all(Stop, You, NewYou),
	get_set(H, NewYou, ToGo, NH),
	ToGo \= [],
	move_push(L, ToGo, NL), !.
move([H|L], [H|NL]):-
	move(L, NL).

delete_all([], L, L).
delete_all([D|Ds], L, Res):-
	delete(L, D, NL),
	delete_all(Ds, NL, Res).

% move_push(+OldLine, +Carried, -NewLine)
move_push(L, [], NL):- !, move(L, NL).	% No more to move, continue
move_push([], _, []):- !, fail.		% End of line, still something to move, fail
move_push([H|_L], _, [NH|_NL]):-	% Stop objects, fail
	property(stop, Stop),
	get_set(H, Stop, Stoppable, NH),
	Stoppable \= [], !, fail.
move_push([H|L], Carried, [NH|NL]):-	% Move and continue moving
	property(you, You),
	property(push, Push),
	append(You, Push, Movable),
	get_set(H, Movable, Going, Remain),
	get_text(Remain, Going, Rest, ToGo),
	append(Carried, Rest, Cell),
	delete(Cell, empty/o, NH),
	move_push(L, ToGo, NL).

get_text(Remain, Going, Rest, [Word/t|Going]):-
	select(Word/t, Remain, Rest),
	!.
get_text(Rest, ToGo, Rest, ToGo).

get_set([], [], [], [empty/o]):- !.
get_set(Cell, [], [], Cell).
get_set(Cell, [S|Ss], [S/o | Selected], Rest):-
	select(S/o, Cell, Others),
	!,
	get_set(Others, Ss, Selected, Rest).
get_set(Cell, [_S|Ss], Selected, Rest):-
	get_set(Cell, Ss, Selected, Rest).



% - Text is always pushable
% - The rest is pass through by default
% Current Properties: You, Win, Push, Stop
% Expansions: Defeat, Sink, Hot, Melt

properties([you, win, push, stop,  defeat, sink, hot, melt]).

% Go through the board to update rules
update_properties(Board):-
	reset_properties,
	maplist(update_rules, Board),
	transpose(Board, TBoard),
	maplist(update_rules, TBoard).

reset_properties:-
	retractall( changes(_) ),
	retractall( property(_,_) ),
	properties(Props),
	maplist(add_prop, Props),
	assert( changes([]) ).

add_prop(P):-
	assert( property(P, []) ).


get_props([], []).
get_props([Var|Vars], [Cell|Cells]):-
	member(Var, Cell),
	get_props(Vars, Cells).

% Check for patterns on the board:
%   bla and bla is bla (e.g., wall and baba is you)
%   bla is bla and bla (e.g., wall is push and sink)
%   bla is bla (e.g., baba is you)
update_rules([]).
update_rules([A,B,C,D,E|T]):-
	get_props([What1/t, and/t, What2/t, is/t, Prop/t], [A,B,C,D,E]),
	!,
	check_change(What1, Prop),
	check_change(What2, Prop),
	update_rules(T).
update_rules([A,B,C,D,E|T]):-
	get_props([What/t, is/t, Prop1/t, and/t, Prop2/t], [A,B,C,D,E]),
	!,
	check_change(What, Prop1),
	check_change(What, Prop2),
	update_rules(T).
update_rules([A,B,C|T]):-
	get_props([What/t, is/t, Prop/t], [A,B,C]),
	!,
	check_change(What, Prop),
	update_rules(T).
update_rules([_|T]):-
	update_rules(T).

% Update rules accordingly
%  (property or changes)
check_change(What, Prop):-
	properties(Ps),
	member(Prop, Ps),		% Change only if Prop is property
	symbol(_, What/o, _),		%    and What is of object type
	!,
	retract( property(Prop, L) ),
	assert( property(Prop, [What|L]) ).
check_change(What1, What2):-
	symbol(_, What1/o, _),		% Changes only if both What1
	symbol(_, What2/o, _),		% and What2 are object types
	!,
	retract( changes(L) ),
	assert( changes([What1/o-What2/o |L]) ).
check_change(_, _).			% Do nothing with worthless phrases (e.g., rock is and)

% Make changes of object types
%  from rules such as 'rock is wall'
change_board(B, NB):-
	maplist(change_line, B, NB).
change_line(L, NL):-
	maplist(change_cell, L, NL).
change_cell(C, NC):-
	maplist(change_element, C, NC).
change_element(E, NE):-
	changes(Changes),
	member(E-NE, Changes),
	!.
change_element(E, E).


% Get board N and translate from input to internal format
board(N, Board):-
	level_map(N, Map),
	maplist(map_map_board, Map, Board).
map_map_board(H, BH):-
	atom_chars(H, L),
	maplist(map_map_line, L, BH).
map_map_line(H, [S]):-
	symbol(H, S, _).


% --- IO Stuff

% Read movement direction
read_dir(Dir):-
	repeat,
	get_code(Code),
	code_dir(Code, Dir),
	!,
	skip_line.

% Valid input codes
code_dir(119, w).
code_dir(97, a).
code_dir(115, s).
code_dir(100, d).
code_dir(117, u).

% Won / Lost Messages
display_win:- nl, write('You won! Congratulations!'), nl.
display_lost:- nl, write('You lost... Try again!'), nl.

% Print the board
print_board([H|T]):-
	length(H, Len),
	maplist(print_lines(Len), [H|T]),
	print_sep(Len).

print_sep(0):- !,
	write('+'), nl.
print_sep(N):-
	write('+ - - - '),
	N1 is N-1,
	print_sep(N1).

print_lines(Len, Line):-
	print_sep(Len),
	maplist(print_all_lines(Line), [1,2,3]).

print_all_lines(Line, N):-
	maplist(print_cell(N), Line),
	write('!'), nl.

print_cell(Line, Cell):-
	write('!'),
	get_symbol(Cell, Line, Write),
	write(Write).

% Handle multiple pieces on same cell (up to 3 visible)
get_symbol([Symbol], Line, Write):-		% One piece, full representation
	!,
	symbol(_, Symbol, Lines),
	nth0(Line, Lines, Write).
get_symbol([A, _B], 1, Write):-			% Two pieces, Top / Blank / Bottom
	!,
	symbol(_, A, [Write|_]).
get_symbol([_A, _B], 2, '       '):- !.
get_symbol([_A, B], 3, Write):-
	!,
	symbol(_, B, [Write|_]).
get_symbol(Symbols, Line, Write):-		% Three pieces, one per line
	length(Symbols, 3),
	!,
	nth1(Line, Symbols, Symbol),
	symbol(_, Symbol, [Write|_]).
get_symbol(_Symbols, _Line, '*******').		% Four or more, *******


% Game pieces in the format (Input, Internal, PrintList)
% Input comes from easy input board format
% Internal representation (X/o for objects, X/t for text)
% PrintList for board display (7 character string + 3x7 ASCII Art)
symbol('.', empty/o,  ['       ', '       ', '       ', '       ']).		% empty
symbol('b', baba/o,   [' =^.^= ', ' /\\_/\\ ', '( o.o )', ' > ^ < ']).		% Baba
symbol('f', flag/o,   ['   |>  ', '   |>  ', '   |   ', '  _|_  ']).		% Flag
symbol('r', rock/o,   ['  (_)  ', '       ', '  .-.  ', ' (___) ']).		% Rock
symbol('w', wall/o,   ['|#|#|#|', '|#|#|#|', '#!#!#!#', '!#!#!#!']).		% Wall

symbol('B', baba/t,   ['  BABA ', '       ', '  BABA ', '       ']).
symbol('F', flag/t,   ['  FLAG ', '       ', '  FLAG ', '       ']).
symbol('R', rock/t,   ['  ROCK ', '       ', '  ROCK ', '       ']).
symbol('W', wall/t,   ['  WALL ', '       ', '  WALL ', '       ']).

symbol('I', is/t,     ['   IS  ', '       ', '   IS  ', '       ']).
symbol('U', you/t,    ['  YOU  ', '       ', '  YOU  ', '       ']).
symbol('!', win/t,    ['  WIN  ', '       ', '  WIN  ', '       ']).
symbol('Q', push/t,   [' PUSH  ', '       ', ' PUSH  ', '       ']).		% Pushable
symbol('Z', stop/t,   [' STOP  ', '       ', ' STOP  ', '       ']).		% Stops movement
symbol('&', and/t,    ['  AND  ', '       ', '  AND  ', '       ']).


symbol('k', keke/o,   [' (O,O) ', '  ,_,  ', ' (O,O) ', ' -"-"- ']).		% Keke
symbol('s', skull/o,  [' (x_x) ', '  .-.  ', ' (o o) ', '  |=|  ']).		% Skull
symbol('a', water/o,  [' ~ ~ ~ ', '  ~ ~  ', ' ~ ~ ~ ', '  ~ ~  ']).		% Water
symbol('v', lava/o,   [' ~^~^~ ', '  o .  ', ' ~^~^~ ', '  ^~^  ']).		% Lava
symbol('g', grass/o,  [' , \' , ', '       ', '  , \'  ', ' \' , \' ']).	% Grass
symbol('h', hedge/o,  ['|-|-|-|', '_______', '_|___|_', '_|___|_']).		% Hedge

symbol('K', keke/t,   [' KEKE  ', '       ', ' KEKE  ', '       ']).
symbol('S', skull/t,  [' SKULL ', '       ', ' SKULL ', '       ']).
symbol('A', water/t,  [' WATER ', '       ', ' WATER ', '       ']).
symbol('V', lava/t,   [' LAVA  ', '       ', ' LAVA  ', '       ']).
symbol('G', grass/t,  [' GRASS ', '       ', ' GRASS ', '       ']).
symbol('H', hedge/t,  [' HEDGE ', '       ', ' HEDGE ', '       ']).
symbol('N', sink/t,   [' SINK  ', '       ', ' SINK  ', '       ']).	% anihilates with block in space
symbol('C', defeat/t, ['DEFEAT ', '       ', 'DEFEAT ', '       ']). 	% anihilates a 'you' block
symbol('J', hot/t,    ['  HOT  ', '       ', '  HOT  ', '       ']).	% anihilates a 'melt' block
symbol('X', melt/t,   [' MELT  ', '       ', ' MELT  ', '       ']).	% is anihilated by hot
