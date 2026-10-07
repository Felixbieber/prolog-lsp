:- module(
             test_messages,
             [run_tests_messages/0]
         ).

:- use_module('../src/lsp_messages', [
                                   process_message/2
                               ]).

:- use_module('../src/lsp_handlers', [
                                register_handler/2
                            ]).

% Tests for process_message/2. Tests also use
% register_handler/2 and retrieve_handler/2
% from src/lsp_handlers.pl

%% run_tests_messages
%
% run all tests for process_message/2

run_tests_messages :-
    test_successful,
    test_failed_handler,
    test_missing_handler,
    write('all messages tests successful.'),
    nl,
    nl.
    

%% test_successful
%
% test for successful call of process_message/2

test_successful :-
    Expected = json(
        [
            jsonrpc=string('2.0'),
            id=number(1),
            result=string(answer)
        ]
    ),
    Testmessage = json(
        [
            jsonrpc=string('2.0'),
            id=number(1),
            method=string(hover),
            params=json([])
        ]
    ),
    register_handler(hover, hovermethod),
    process_message(Testmessage, Reply),
    Reply == Expected,
    write('test successful message: success'),
    nl.

% hovermethod(_, -Reply)
%
% auxiliary function for test_successful

hovermethod(_, Reply) :-
    Reply = string(answer).


%% test_failed_handler
%
% tests whether process_message returns the correct error
% message when the registered handler fails

test_failed_handler :-
    Expected = json(
        [
            jsonrpc=string('2.0'),
            id=number(1),
            error=json([
                           code=number(-32603),
                           message=string('Registered handler failed.')
                       ])
        ]
    ),
    Testmessage = json(
        [
            jsonrpc=string('2.0'),
            id=number(1),
            method=string(hovertwo),
            params=json([])
        ]
    ),
    register_handler(hovertwo, hovermethod_fail),
    process_message(Testmessage, Reply),
    Reply == Expected,
    write('test failed handler: success'),
    nl.

% hovermethod_fail(_, _)
%
% auxiliary function for test_failed_handler

hovermethod_fail(_, _) :-
    false.


%% test_missing_handler
%
% tests whether process_message returns the correct error
% message when there is no registered handler

test_missing_handler :-
    Expected = json(
        [
            jsonrpc=string('2.0'),
            id=number(1),
            error=json([
                           code=number(-32601),
                           message=string('No handler registered for this method.')
                       ])
        ]
    ),
    Testmessage = json(
        [
            jsonrpc=string('2.0'),
            id=number(1),
            method=string(hoverthree),
            params=json([])
        ]
    ),
    process_message(Testmessage, Reply),
    Reply == Expected,
    write('test no registered handler: success'),
    nl.