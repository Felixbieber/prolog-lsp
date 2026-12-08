:- module(
             lsp_io,
             [read_message/1, send_message/1, detect_os/0]
         ).

:- use_module('../src/lsp_logging', [log_message/3]).
:- use_module('../deps/json_parser', [json_write/2, json_parse/2]).
:- use_module('../src/lsp_messages', [send_message_check/0]).
:- use_module(library(lists)).

:- set_prolog_flag(double_quotes, codes).

:- dynamic is_windows/0.

% module for reading incoming JSON RPC messages
% and sending JSON RPC messages back

% ----------

%% read_message(-Message)
%
% reads the next LSP-Message that is received via
% the input stream

read_message(Message) :-
    log_message('Waiting for a message...~n', [], 4),
    current_input(Stream),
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
        % That sequence can get auto translated to 10 10.
        ( append(_, [13,10,13,10], Newcur) ; append(_, [10, 10], Newcur))
    ->
        Header = Newcur
    ;
        read_header(Stream, Newcur, Header)
    ).


% extract_length(+Header, -Length)
%
% Length is the content length specified in Header

extract_length(HeaderCodes, Length) :-
    atom_codes('Content-Length: ', SearchCodes),
    % The protocol does not guarantee that Content-Length
    % is the first part of the header
    append(_, Rest1, HeaderCodes),
    append(SearchCodes, Rest2, Rest1),
    extract_digits(Rest2, Lengthcodes),
    number_codes(Length, Lengthcodes),
    !.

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
%
% checks whether the Message can be
% sent to the client,
% converts Message into JSON format,
% creates the LSP-header and sends
% the message via the output stream

send_message(Message) :-
    (
        can_send_message(Message)
    ->
        log_message('Sending message to the client...~n', [], 5),
        current_output(Stream),
        create_json(Message, Reply),
        write_message(Reply, Stream),
        flush_output(Stream)
    ;
        log_message('Message ~w could not be sent to the client due to invalid server state.~n', [Message], 5)
    ).

% can_send_message(+Message)
%
% checks the server state and the message content
% to determine whether it can be sent to the client

can_send_message(_) :-
    send_message_check,
    !.
can_send_message(json(Messagecontent)) :-
    % LSP expects error messages if the server
    % receives requests despite being in shutdown
    % or uninitialized states.
    member(error=_, Messagecontent),
    !.
can_send_message(json(Messagecontent)) :-
    % When the server is in shutdown mode after receiving
    % the shutdown request, the 'null' reply to that request
    % must still be sent to the client
    member(result=(@(null)), Messagecontent),
    !.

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

% get_byte_length(+Codes, -Bytelength)
%
% Bytelength is the size if Codes after
% conversion into bytes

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
% after the message has been sent and whether the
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

% ----------

%% detect_os
%
% Checks whether Prolog is running on Windows or not.
% On Windows, outgoing messages have to be built slightly
% differently.

detect_os :-
    prolog_flag(host_type, Hosttype),
    (
        sub_atom(Hosttype, _, _, _, 'win32')
    ->
        assertz(is_windows),
        log_message('Windows detected.~n', [], 3)
    ;
        log_message('OS is not Windows.~n', [], 3)
    ).