:- module(
             lsp_io,
             [read_message/1, read_message/2, send_message/1, send_message/2]
         ).

:- use_module('../src/lsp_logging', [log_message/3]).
:- use_module('../deps/json_parser', [json_write/2, json_parse/2]).
:- use_module('../src/lsp_utils', [utf8_bytes_to_codes/2, utf8_codes_to_bytes/2]).
:- use_module(library(lists)).

:- set_prolog_flag(double_quotes, codes).

% module for reading incoming JSON RPC messages
% and sending JSON RPC messages back

% ----------

%% read_message(-Message)
%% read_message(+Stream, +Message)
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
    utf8_bytes_to_codes(Json, Newjson),
    json_parse(Newjson, Message).

% read_header(+Stream, -Header)
% 
% Header contains the header of the LSP-Message
% that is sent via Stream

read_header(Stream, Header) :-
    get_byte(Stream, Byte),
    read_header(Stream, Byte, [], Header).
read_header(Stream, 13, Cur, Cur) :-
    % LSP headers end with 13 10 13 10 (\r\n\r\n)
    get_byte(Stream, 10),
    get_byte(Stream, 13),
    get_byte(Stream, 10).
read_header(Stream, Code, Cur, Header) :-
    append(Cur, [Code], New),
    get_byte(Stream, Next),
    read_header(Stream, Next, New, Header).

% extract_length(+ Header, -Length)
%
% Length is the content length specified in Header

extract_length([New | Rest], Length) :-
    % extracts the length from the header
    skip_to_length(New, Rest, Cut),
    extract_digits(Cut, Lengthcodes),
    number_codes(Length, Lengthcodes).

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
extract_digits([], []).

% read_length(+Stream, +Length, -Json)
%
% Json contains the next in Length specified
% amount of bytes from Stream

read_length(Stream, Length, Json) :-
    read_length(Stream, Length, [], Reversedjson),
    reverse(Reversedjson, Json).
read_length(_, 0, Cur, Cur).
read_length(Stream, Length, Cur, Json) :-
    get_byte(Stream, Code),
    NewLength is Length - 1,
    read_length(Stream, NewLength, [Code | Cur], Json).

% ----------

%% send_message(+Message)
%% send_message(+Message, +Stream)
%
% converts Message into utf-8 bytes,
% creates the LSP-header and sends
% the message via Stream

send_message(Message) :-
    log_message('Sending message to the client...~n', [], 4),
    current_output(Stream),
    utf8_codes_to_bytes(Message, NewMessage),
    send_message(NewMessage, Stream).
send_message(Message, Stream) :-
    create_json(Message, Reply),
    write_message(Reply, Stream),
    flush_output(Stream).

% write_message(+Messgae, +Stream)
%
% writes Message onto Stream

write_message([],_):- !.
write_message([First|Rest], Stream) :-
    put_byte(Stream, First),
    write_message(Rest, Stream).

% create_json(+Message, -Reply)
%
% Reply is Message converted into JSON format

create_json(Message, Reply) :-
    json_write(Message, Json),
    length(Json, Length),
    number_codes(Length, Lengthcode),
    build_message(Lengthcode, Json, Reply).

% build_message(+Length, +Json, -Reply)
%
% Reply is the full LSP reply consisting of the
% header, which includes Length, and Json

build_message(Length, Json, Reply) :-
    append("Content-Length: ", Length, Temp),
    append(Temp, [13,10,13,10], Ntemp),
    append(Ntemp, Json, Reply).
