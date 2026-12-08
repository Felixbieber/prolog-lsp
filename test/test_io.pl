:- module(
             test_io,
             [run_tests_io/0]
         ).

:- use_module('../src/lsp_io', [
                                   read_message/1,
                                   send_message/2
                               ]).
:- use_module('../src/lsp_utils', [read_stream_to_bytes/2]).

:- set_prolog_flag(double_quotes, codes).

% tests for src/lsp_io.pl

% Used during early development, not usable
% anymore with I/O changes made during LSP testing.

%% run_tests_io
%
% run tests for all predicates from the lsp_io-module

run_tests_io :-
    test_read_message,
    test_send_message,
    write('all io tests successful.'),
    nl,
    nl.
    

%% test_read_message
%
% tests the read_message/1 predicate

test_read_message :-
    Expected = json(
        [
            jsonrpc=string('2.0'),
            id=number(1),
            method=string(initialize),
            params=json([])
        ]
    ),
    open('test_io_input.txt', read, Stream),
    set_input(Stream),
    read_message(Message),
    Expected == Message,
    write('test_read: success'),
    nl,
    close(Stream).

%% build_test_read_file
%
% builds the text file used in test_read_message/0.
% File needs to be build in binary, otherwise CR and
% LF don't get inserted properly.
% Only needs to be called again if 'test_io_input.txt'
% gets emptied or corrupted.

build_test_read_file :-
    open('test_io_input.txt', write, Stream),
    write_text("Content-Length: 58", Stream),
    put_byte(Stream, 13), put_byte(Stream, 10), 
    put_byte(Stream, 13), put_byte(Stream, 10),
    write_text("{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{}}", Stream),
    close(Stream).

% write_text(+Text, +Stream)
%
% writes Text into Stream, byte by byte

write_text([],_):- !.
write_text([First|Rest], Stream) :-
    put_byte(Stream, First),
    write_text(Rest, Stream).


%% test_send_message
%
% tests the send_message/2 predicate

test_send_message :-
    Expected = "Content-Length: 58\r\n\r\n{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{}}",
    open('test_io_output.txt', write, Stream),
    send_message(json([jsonrpc=string('2.0'),id=number(1),method=string(initialize),params=json([])]), Stream),
    close(Stream),
    open('test_io_output.txt', read, ResultStream),
    read_stream_to_bytes(ResultStream, Result),
    close(ResultStream),
    Expected == Result,
    write('test_send: success'),
    empty_file('test_io_output.txt'),
    nl.

% empty_file(+File)
%
% removes the contents of the textfile File

empty_file(File) :-
    open(File, write, Stream),
    close(Stream).


