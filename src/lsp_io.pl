:- module(
             lsp_io,
             [read_message/1, read_message/2, send_message/1, send_message/2]
         ).

:- use_module('../src/lsp_logging', [log_message/3]).
:- use_module('../deps/json_parser', [json_write/2, json_parse/2]).
:- use_module('../src/lsp_messages', [send_message_check/0]).
:- use_module(library(lists)).

:- set_prolog_flag(double_quotes, codes).

:- dynamic is_windows/0.
:- dynamic os_check/0.

% module for reading incoming JSON RPC messages
% and sending JSON RPC messages back

% ----------

%% read_message(-Message)
%% read_message(+Stream, -Message)
%
% reads the next LSP-Message that is received via
% Stream and converts it to UTF-8 Code 

read_message(Message) :-
    log_message('Waiting for a message...~n', [], 4),
    current_input(Stream),
    read_message(Stream, Message).
read_message(Stream, Message) :-
    read_header(Stream, Header),
    extract_length(Header, Length),
    read_length(Stream, Length, Json),
    json_parse(Json, Message).

% read_header(+Stream, -Header)
% 
% Header contains the header of the LSP-Message
% that is sent via Stream

read_header(Stream, Header) :-
    read_header(Stream, [], Header).
read_header(Stream, Cur, Header) :-
    get_code(Stream, Code),
    append(Cur, [Code], Newcur),
    (
        % LSP headers end with the codes 13 10 13 10.
        % On windows, that sequence can get auto translated to 10 10.
        ( append(_, [13,10,13,10], Newcur) ; append(_, [10, 10], Newcur))
    ->
        Header = Newcur,
        check_and_set_os(Header)
    ;
        read_header(Stream, Newcur, Header)
    ).

% check_and_set_os(+Header)
%
% checks whether windows automatic CRLF translation has
% taken place, and if yes, the is_windows flag is set.
% The os_check flag makes sure that this check only occurs once.

check_and_set_os(_) :-
    os_check,
    !.
check_and_set_os(Header) :-
    assertz(os_check),
    (
        append(_, [10,10], Header)
    ->
        log_message('Windows CRLF translation detected.', [], 3),
        assertz(is_windows)
    ;
        true
    ).

% extract_length(+ Header, -Length)
%
% Length is the content length specified in Header

extract_length(HeaderCodes, Length) :-
    atom_codes('Content-Length: ', SearchCodes),
    append(_, Rest1, HeaderCodes),
    append(SearchCodes, Rest2, Rest1),
    extract_digits(Rest2, Lengthcodes),
    number_codes(Length, Lengthcodes),
    !.

% skip_to_length(+First, +Rest, -Cut)
%
% First is the first symbol of the Header,
% Rest contains the remaining Symbols,
% Cut contains the length

skip_to_length(32, Rest, Rest) :- !.    % 32 is ASCII for space
skip_to_length(_, [New | Rest], Cut) :-
    skip_to_length(New, Rest, Cut).

% extract_digits(+Header, -Digits)
%
% Header is the part of the header startintg with
% the number of the content length. Digits includes all
% digits that follow.
% This predicate makes sure that only the digits are
% extracted, even if the header includes the optional
% content type as as well.

extract_digits([First | Rest], [First | Numbers]) :-
    First >= 48,
    First =< 57,
    !,
    extract_digits(Rest, Numbers).
extract_digits(_, []).

% read_length(+Stream, +Length, -Json)
%
% Json contains the next in Length specified
% amount of bytes from Stream

read_length(Stream, Length, Json) :-
    read_length(Stream, Length, [], Reversedjson),
    reverse(Reversedjson, Json).
read_length(_, 0, Cur, Cur).
read_length(Stream, Length, Cur, Json) :-
    get_code(Stream, Code),
    char_byte_size(Code, Bytesize),
    NewLength is Length - Bytesize,
    read_length(Stream, NewLength, [Code | Cur], Json).

% char_byte_size(+Code, -Bytesize)
%
% Code is a Unicode/UTF-8 Code, Bytesize is
% the number of bytes that Code takes up.

char_byte_size(Code, 1) :-
    Code =< 127,
    !.
char_byte_size(Code, 2) :-
    Code =< 2047,
    !.
char_byte_size(Code, 3) :-
    Code =< 65535,
    !.
char_byte_size(Code, 4) :-
    Code > 65535.

% ----------

%% send_message(+Message)
%% send_message(+Message, +Stream)
%
% converts Message into utf-8 bytes,
% creates the LSP-header and sends
% the message via Stream

send_message(Message) :-
    (
        send_message_check
    ->
        log_message('Sending message to the client...~n', [], 5),
        current_output(Stream),
        send_message(Message, Stream)
    ;
        true
    ).
send_message(Message, Stream) :-
    create_json(Message, Reply),
    write_message(Reply, Stream),
    flush_output(Stream).

% write_message(+Messgae, +Stream)
%
% writes Message onto Stream

write_message([],_):- !.
write_message([First|Rest], Stream) :-
    put_code(Stream, First),
    write_message(Rest, Stream).

% create_json(+Message, -Reply)
%
% Reply is Message converted into JSON format

create_json(Message, Reply) :-
    json_write(Message, Json),
    get_byte_length(Json, Length),
    number_codes(Length, Lengthcode),
    build_message(Lengthcode, Json, Reply).

get_byte_length(Codes, Bytelength) :-
    get_byte_length(Codes, 0, Bytelength).
get_byte_length([], Cur, Cur).
get_byte_length([Code|Rest], Cur, Bytelength) :-
    char_byte_size(Code, Size),
    Newcur is Cur + Size,
    get_byte_length(Rest, Newcur, Bytelength).

% build_message(+Length, +Json, -Reply)
%
% Reply is the full LSP reply consisting of the
% header, which includes Length, and Json.
% The is_windows flag is used to determine whether
% windows automatic CLRF translation will activate
% after the message has been send and whether the
% message needs to be adjusted accordingly.

build_message(Length, Json, Reply) :-
    append("Content-Length: ", Length, Temp),
    (
        is_windows
    ->
        append(Temp, [10,10], Ntemp)
    ;
        append(Temp, [13,10,13,10], Ntemp)
    ),
    append(Ntemp, Json, Reply).
