:- use_module('prolog-lsp/src/lsp', [
                        lsp_start/0,
                        lsp_register_handler/2,
                        lsp_delete_handler/1,
                        lsp_send_request/4,
                        lsp_send_notification/2,
                        lsp_log/3,
                        lsp_log_level/1,
                        lsp_activate_document_sync/0,
                        lsp_get_document/3
                    ]).

:- use_module(library(lists), [nth0/3, append/2, reverse/2, prefix_length/3]).


start_server :-
    lsp_log_level(3),
    lsp_register_handler(initialize, initialize_handler),
    %lsp_register_handler(shutdown, shutdown_handler),
    lsp_register_handler('textDocument/hover', hover_handler),
    lsp_register_handler('textDocument/completion', completion_handler),
    lsp_register_handler('initialized', initialized_handler),
    lsp_register_handler('response', response_handler),
    lsp_activate_document_sync,
    lsp_start,
    halt(0).


initialize_handler(_, Reply) :-
    Reply = json([
        capabilities=json([
                      textDocumentSync=number(1),
                      hoverProvider='@'(true),
                      completionProvider=json([])
                  ])
    ]).
    %lsp_log('Initialize handler called', [], 3).


%shutdown_handler(_).


hover_handler(Params, Reply) :-
    member(textDocument=json(TextDoc), Params),
    member(uri=string(Uri), TextDoc),
    member(position=json(Position), Params),
    member(line=number(Line), Position),
    member(character=number(Char), Position),
    (
        lsp_get_document(Uri, Version, Text),
        Version >= 0,
        extract_word(Line, Char, Text, Word),
        find_definition(Text, Word, Definition)
    ->
        Reply = json([
            contents=json([
                kind=string('markdown'),
                value=string(Definition)
            ])
        ])
    ;
        Reply = @(null)
    ).


completion_handler(Params, Reply) :-
    %lsp_log('Autocomplete handler called', [], 3),
    member(textDocument=json(TextDoc), Params),
    member(uri=string(Uri), TextDoc),
    member(position=json(Position), Params),
    member(line=number(Line), Position),
    member(character=number(Char), Position),
    (
        lsp_get_document(Uri, Version, Text),
        Version >= 0
    ->
        atom_codes(Text, Codes),
        split_lines(Codes, Lines),
        extract_prefix(Line, Char, Lines, Prefix),
        collect_predicates(Lines, Preds),
        filter_predicates(Preds, Prefix, FilteredPreds),
        create_comp_reply(FilteredPreds, RawReply),
        Reply = json([
            isIncomplete='@'(true),
            items=array(RawReply)
        ])
    ;
        Reply = array([])
    ).


response_handler(_, _, _, Response) :-
    Response = result(json([title=string(Answer)])),
    lsp_log("Answer to pop up message received: ~w", [Answer], 3).


initialized_handler(_) :-
    Request = json([
        type=number(3),
        message=string('Pop up test'),
        actions=array([
            json([title=string('Yes')]),
            json([title=string('No')])
        ])
    ]),
    lsp_send_request('window/showMessageRequest', Request, 'Popup Context', _).




% auxiliary predicates for hover_handler/2

% extract_word(+Line, +Char, +Text, -Word)
%
% Line and Char are the positional arguments given
% via the completion request. Word is the word
% within Text at that position.

extract_word(Line, Char, Text, Word) :-
    atom_codes(Text, Codes),
    split_lines(Codes, Lines),
    nth0(Line, Lines, WordLine),
    get_word(WordLine, Char, WordCodes),
    atom_codes(Word, WordCodes).

% split_lines(+Codes, -Lines)
%
% Codes is a list of codes of a document,
% Lines is the same list of codes split into
% its lines.

split_lines(Codes, [Line|Rest]) :-
    next_line(Codes, RestCodes, More, Line),
    (
        More == true
    ->
        split_lines(RestCodes, Rest)
    ;
        Rest = []
    ).
next_line([], [], false, []).
next_line([13, 10|Rest], Rest, true, []) :-
    !.
next_line([10|Rest], Rest, true, []) :-
    !.
next_line([Code|Rest], RestCodes, More, [Code|Line]) :-
    next_line(Rest, RestCodes, More, Line).

% get_word(+WordLine, +Char, -Word)
%
% Word is the word at position Char
% within Wordline

get_word(WordLine, Char, Word) :-
    get_word(WordLine, Char, [], 0, Word).
get_word([], Char, CurWord, CurIndex, Word) :-
    CurIndex > Char,
    CurWord \= [],
    Word = CurWord.
get_word([Next|Rest], Char, CurWord, CurIndex, Word) :-
    is_word_separator(Next),
    !,
    (
        CurIndex < Char
    ->
        NCurIndex is CurIndex + 1,
        get_word(Rest, Char, [], NCurIndex, Word)
    ;
        (
            CurIndex > Char,
            CurWord \= [],
            Word = CurWord
        )
    ).
get_word([Next|Rest], Char, CurWord, CurIndex, Word) :-
    append(CurWord, [Next], NCurWord),
    NCurIndex is CurIndex + 1,
    get_word(Rest, Char, NCurWord, NCurIndex, Word).

% is_word_separator(+Char)
%
% Checks whether Char is a word separator.
% (Everything outside of letters, numbers and underscores)

is_word_separator(Char) :-
    \+ (
            Char >= 0'a,
            Char =< 0'z
        ;
            Char >= 0'A,
            Char =< 0'Z
        ;
            Char >= 0'0,
            Char =< 0'9
        ;
            Char == 0'_
        ).



% find_definition(+Text, +Word, -Definition)
%
% Finds the Definition of Word within Text.

find_definition(Text, Word, Definition) :-
    atom_codes(Text, Codes),
    atom_codes(Word, WordCodes),
    split_lines(Codes, Lines),
    find_definition_line(Lines, WordCodes, DefLine, RestLines),
    extract_definition([DefLine|RestLines], none, DefLines),
    join_lines(DefLines, DefCodes),
    format_definition(WordCodes, DefCodes, Definition).

% find_definition_line(+Lines, +WordCodes, -DefLine, -RestLines)
%
% DefLine is the line in Lines where the word in WordCodes (the word translated into
% a list of codes) is defined. RestLines includes the lines after the predicate head.

find_definition_line([DefLine|Rest], WordCodes, DefLine, Rest) :-
    append(WordCodes, LineRest, DefLine),
    is_definition_symbol(LineRest),
    !.
find_definition_line([_|Rest], WordCodes, DefLine, RestLines) :-
    find_definition_line(Rest, WordCodes, DefLine, RestLines).

% is_definition_symbol(+Symbol)
%
% checks whether Symbol is a definition delimiter
% definition delimiters are '(', '.', ':-' and ' :-'.

is_definition_symbol([0'(|_]).
is_definition_symbol([0'.|_]).
is_definition_symbol([0':, 0'-|_]).
is_definition_symbol([32, 0':, 0'-|_]).

% extract_definition(Lines, Quote, DefLines)
%
% Lines starts with a definition, DefLines includes all
% lines of that definition. Quote keeps track of whether
% the previous line ended with an open quote to make
% sure a period inside of a quote is not incorrectly
% identified as the end of the definition.

extract_definition([], _, []).
extract_definition([Line|Rest], QuoteIn, [Line|MLines]) :-
    clean_line(Line, QuoteIn, CleanLine, QuoteOut),
    (
        QuoteOut == none,
        append(_, [46], CleanLine)
    ->
        MLines = []
    ;
        extract_definition(Rest, QuoteOut, MLines)
    ).

% clean_line(+Line, +QuoteIn, -CleanLine, -QuoteOut)
%
% Cleans up a line to check whether or not it is the
% last line of a definition. CleanLine is Line with
% whitespaces, comments and Quotes removed. QuoteIn
% is used to track whether the previous line ended
% with an open quote. If Line ends with an open
% quote, QuoteOut is bound to that type of quote.

clean_line([], Quote, [], Quote).
clean_line([92, _|Rest], Quote, Clean, QuoteOut) :-
    Quote \== none,
    !,
    clean_line(Rest, Quote, Clean, QuoteOut).
clean_line([Quote|Rest], Quote, Clean, QuoteOut) :-
    Quote \== none,
    !,
    clean_line(Rest, none, Clean, QuoteOut).
clean_line([_|Rest], Quote, Clean, QuoteOut) :-
    Quote \== none,
    !,
    clean_line(Rest, Quote, Clean, QuoteOut).
clean_line([37|_], none, [], none) :-
    !.
clean_line([48, 39, 92, C|Rest], none, [48, 39, 92, C|Clean], QuoteOut) :-
    !,
    clean_line(Rest, none, Clean, QuoteOut).
clean_line([48, 39, C|Rest], none, [48, 39, C|Clean], QuoteOut) :-
    !,
    clean_line(Rest, none, Clean, QuoteOut).
clean_line([Q|Rest], none, Clean, QuoteOut) :-
    (
        Q == 34
    ;
        Q == 39
    ),
    !,
    clean_line(Rest, Q, Clean, QuoteOut).
clean_line([C|Rest], none, Clean, QuoteOut) :-
    (
        C == 32
    ;
        C == 9
    ;
        C == 13
    ),
    !,
    clean_line(Rest, none, Clean, QuoteOut).
clean_line([C|Rest], none, [C|Clean], QuoteOut) :-
    clean_line(Rest, none, Clean, QuoteOut).

% join_lines(+LineList, -CodeList)
%
% collects all lines in LineList to create one
% list of codes

join_lines([], []).
join_lines([Line], Line) :-
    !.
join_lines([Line|Rest], Joined) :-
    join_lines(Rest, RestJoined),
    append(Line, [10|RestJoined], Joined).

format_definition(WordCodes, DefCodes, Definition) :-
    append([
        "**Definition of `", WordCodes, "`:**\n\n```prolog\n",
        DefCodes,
        "\n```"
    ], RDefinition),
    atom_codes(Definition, RDefinition).



% auxiliary predicates for completion_handler/2

% collect_predicates(+Lines, -Preds)
%
% Preds consists of the the heads of the
% definitions of all predicates defined
% in Lines

collect_predicates(Lines, Preds) :-
    collect_predicates(Lines, [], Preds).
collect_predicates([], CurPreds, CurPreds) :-
    !.
collect_predicates(Lines, CurPreds, Preds) :-
    get_next_predicate(Lines, NLines, NextPred),
    (
        \+ member(NextPred, CurPreds),
        \+ NextPred == false
    ->
        append(CurPreds, [NextPred], NCurPreds)
    ;
        NCurPreds = CurPreds
    ),
    collect_predicates(NLines, NCurPreds, Preds).

% get_next_predicate(+Lines, -NLines, -NextPred)
%
% Analyses Lines to find the next predicate definition.
% NLines includes all lines after NextPred.

get_next_predicate([], [], false).
get_next_predicate([Line|RestLines], NLines, NextPred) :-
    (
        is_predicate_line(Line),
        extract_predicate_head(Line, NextPred)
    ->
        NLines = RestLines
    ;
        get_next_predicate(RestLines, NLines, NextPred)
    ).

% is_predicate_line(+Line)
%
% checks whether Line includes a predicate
% head by checking whether it starts with a
% lowercase letter

is_predicate_line([Char|_]) :-
    Char >= 0'a,
    Char =< 0'z.

% extract_predicate_head(+Line, -NextPred)
%
% Line is a line that includes a predicate
% head. NextPred is that predicate head
% extracted from Line.

extract_predicate_head(Line, NextPred) :-
    extract_predicate_head(Line, [], NextPred).
extract_predicate_head([40|Rest], Cur, NextPred) :-
    !,
    append(Cur, [40], NewCur),
    extract_predicate_head(Rest, NewCur, 1, NextPred).
extract_predicate_head([32|_], Cur, Cur) :-
    !.
extract_predicate_head([46|_], Cur, Cur) :-
    !.
extract_predicate_head([58, 45|_], Cur, Cur) :-
    !.
extract_predicate_head([Char|Rest], Cur, NextPred) :-
    append(Cur, [Char], NCur),
    extract_predicate_head(Rest, NCur, NextPred).
extract_predicate_head([40|Rest], Cur, ParanthesesCount, NextPred) :-
    !,
    append(Cur, [40], NCur),
    NParanthesesCount is ParanthesesCount + 1,
    extract_predicate_head(Rest, NCur, NParanthesesCount, NextPred).
extract_predicate_head([41|Rest], Cur, ParanthesesCount, NextPred) :-
    !,
    append(Cur, [41], NCur),
    NParanthesesCount is ParanthesesCount - 1,
    (
        NParanthesesCount == 0
    ->
        NextPred = NCur
    ;
        extract_predicate_head(Rest, NCur, NParanthesesCount, NextPred)
    ).
extract_predicate_head([Char|Rest], Cur, ParanthesesCount, NextPred) :-
    append(Cur, [Char], NCur),
    extract_predicate_head(Rest, NCur, ParanthesesCount, NextPred).

% ctreate_comp_reply(+Preds, -Reply)
%
% Preds is a list of predicate heads.
% Reply is the same list formatted into
% the appropriate response format

create_comp_reply([], []).
create_comp_reply([Pred|Rest], Reply) :-
    atom_codes(PredAtom, Pred),
    CurPred = json([
        label=string(PredAtom),
        kind=number(3),
        insertText=string(PredAtom)
    ]),
    Reply = [CurPred|OReply],
    create_comp_reply(Rest, OReply).

% extract_prefix(+Line, +Char, +Lines, -Prefix)
%
% Line and Char are the positional arguments given
% via the LSP completion request.
% Lines are all lines of the document.
% Prefix is the word that has been written by the
% user that is meant to be completed.

extract_prefix(Line, Char, Lines, Prefix) :-
    nth0(Line, Lines, CurLine),
    get_prefix(CurLine, Char, [], 0, Prefix).
get_prefix(_, Char, CurPrefix, Char, CurPrefix) :-
    !.
get_prefix([], _, CurPrefix, _, CurPrefix) :-
    !.
get_prefix([Next|Rest], Char, _, CurIndex, Prefix) :-
    is_word_separator(Next),
    !,
    NCurIndex is CurIndex + 1,
    get_prefix(Rest, Char, [], NCurIndex, Prefix).
get_prefix([Next|Rest], Char, CurPrefix, CurIndex, Prefix) :-
    append(CurPrefix, [Next], NCurPrefix),
    NCurIndex is CurIndex + 1,
    get_prefix(Rest, Char, NCurPrefix, NCurIndex, Prefix).

% filter_predicates(+Preds, +Prefix, -Filtered)
%
% Preds is a list of all predicates, Prefix is
% the word that is to be completed.
% Filtered includes all predicates that start
% with Prefix.

filter_predicates([], _, []).
filter_predicates([Pred|Rest], Prefix, Filtered) :-
    (
        append(Prefix, _, Pred)
    ->
        Filtered = [Pred|RestFiltered]
    ;
        Filtered = RestFiltered
    ),
    filter_predicates(Rest, Prefix, RestFiltered).


