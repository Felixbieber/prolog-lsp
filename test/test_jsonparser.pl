:- use_module('../deps/json_parser', [json_write/2, json_parse/2]).
:- use_module(library(codesio)).

run_tests_parser :-
        test_parse,
        test_write,
        test_write_and_read.

test_parse :-
        Expected = json([
                jsonrpc=string('2.01'),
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