:- module(
             test_jsonparser,
             [run_tests_parser/0]
         ).

:- use_module('../deps/json_parser', [json_write/2, json_parse/2]).

% tests for deps/json_parser.pl

%% run_tests_parser
%
% run tests for deps/json_parser.pl

run_tests_parser :-
    test_parse,
    test_write,
    test_write_and_read,
    write('all parser tests successful.'),
    nl,
    nl.


%% test_parse
%
% tests json_parse/2

test_parse :-
    Expected = json([
        jsonrpc=string('2.0'),
        id=number(1),
        method=string(initialize)
    ]),
    json_parse(
        "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\"}",
        Json
    ),
    Expected == Json,
    write('test_parse: success'),
    nl.


%% test_write
%
% tests json_write/2

test_write :-
    Expected = "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\"}",
    Json = json([
        jsonrpc=string(2.0),
        id=number(1),
        method=string(initialize)
    ]),
    json_write(Json, Codes),
    Codes == Expected,
    write('test_write: success'),
    nl.


%% test_write_and_read
%
% tests both json_write/2 and json_parse/2.
% parses a JSON RPC message into a prolog
% term and then back into a JSON RPC message 

test_write_and_read :-
    Json = json([
        jsonrpc=string('2.0'),
        id=number(1),
        method=string(initialize)
    ]),
    json_write(Json, Codes),
    json_parse(Codes, Result),
    Json == Result,
    write('test_write_and_read: success'),
    nl.