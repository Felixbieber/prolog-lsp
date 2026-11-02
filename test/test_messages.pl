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
% register_handler/2 from src/lsp_handlers.pl

%% run_tests_messages
%
% run all tests for process_message/2

run_tests_messages :-
    test_request_before_init,
    test_exit_before_init,
    test_init,
    test_client_response,
    test_special_message,
    test_request,
    test_error,
    test_failed_handler,
    test_missing_handler,
    test_shutdown,
    test_request_during_shutdown,
    test_exit,
    write('all messages tests successful.'),
    nl,
    nl.
    

% test_request_before_init
%
% tests whether process_message/2 sends the correct
% error when a request is send before the server has
% been initialized

test_request_before_init :-
    expected_error(json([
                           code=number(-32002),
                           message=string('Server has not been initialized.')
                       ]),
                   Expected),
    testmessage(string(hover), Testmessage),
    process_message(Testmessage, Reply),
    Reply == Expected,
    write('test request before init: success'),
    nl.


% test_exit_before_init
%
% tests whether process_message/2 handles an exit message
% that was send before the server has been initialized
% correctly by setting Reply to 'exit'

test_exit_before_init :-
    testmessage(string(exit), Testmessage),
    process_message(Testmessage, Reply),
    Reply == 'exit',
    write('test exit before init: success'),
    nl.


% test_init
%
% tests whether process_message/2 handles the 'initialize'
% method correctly

test_init :-
    expected_result(string(success), Expected),
    testmessage(string(initialize), Testmessage),
    register_handler('initialize', init_handler),
    process_message(Testmessage, Reply),
    Reply == Expected,
    write('test initialization: success'),
    nl.
    
% init_handler(_, -Answer)
%
% auxiliary function for test_init

init_handler(_, string(success)).
    

% test_client_response
%
% tests whether process_message handles responses to
% requests from the server correctly

test_client_response :-
    Testmessage = json(
        [
            jsonrpc=string('2.0'),
            id=number(1),
            result=string(answer),
            params=json([])
        ]
    ),
    register_handler('response', handler_response),
    process_message(Testmessage, Reply),
    Reply == 'ignore',
    write('test client response: success'),
    nl.

% handler_response(_, _)
%
% auxiliary function for test_client_response

handler_response(_, _).
    

% test_special_message
%
% tests whether special messages (those starting with $/)
% are handled correctly

test_special_message :-
    testmessage(string('$/specialrequest'), Testmessage),
    testnotification(string('$/specialnotification'), Testmessagetwo),
    expected_error(json(
        [
                code=number(-32601),
                message=string('No handler registered for this method.')
        ]
    ), Expected),
    process_message(Testmessage, Reply),
    process_message(Testmessagetwo, Replytwo),
    Reply == Expected,
    Replytwo == 'ignore',
    write('test special message: success'),
    nl.
    

% test_request
%
% tests whether process_message/2 handles a regular request
% correctly

test_request :-
    expected_result(string(answer), Expected),
    testmessage(string(hover), Testmessage),
    register_handler(hover, hovermethod),
    process_message(Testmessage, Reply),
    Reply == Expected,
    write('test request: success'),
    nl.

% hovermethod(_, -Reply)
%
% auxiliary function for test_successful

hovermethod(_, Reply) :-
    Reply = string(answer).


% test_error
%
% tests whether process_message/2 functions correctly
% when the handler returns an error message

test_error :-
    expected_error(json([
                           code=number(-32603),
                           message=string('Errormessage')
                       ]), Expected),
    testmessage(string(testmethod), Testmessage),
    register_handler(testmethod, testmethod_error),
    process_message(Testmessage, Reply),
    Reply == Expected,
    write('test handler sends error: success'),
    nl.

% testmethod_error(_, -Reply)
%
% auxiliary function for test_error

testmethod_error(_, Reply) :-
    Reply = error(-32603, 'Errormessage').


% test_failed_handler
%
% tests whether process_message returns the correct error
% message when the registered handler fails

test_failed_handler :-
    expected_error(json([
                           code=number(-32603),
                           message=string('Registered handler failed.')
                       ]), Expected),
    testmessage(string(hovertwo), Testmessage),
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


% test_missing_handler
%
% tests whether process_message returns the correct error
% message when there is no registered handler

test_missing_handler :-
    expected_error(json([
                           code=number(-32601),
                           message=string('No handler registered for this method.')
                       ]), Expected),
    testmessage(string(hoverthree), Testmessage),
    process_message(Testmessage, Reply),
    Reply == Expected,
    write('test no registered handler: success'),
    nl.


% test_shutdown
% 
% tests whether process_message/2 handles the 'shutdown'
% method correctly

test_shutdown :-
    expected_result(@(null), Expected),
    testmessage(string(shutdown), Testmessage),
    register_handler(shutdown, handler_shutdown),
    process_message(Testmessage, Reply),
    Expected == Reply,
    write('test shutdown: success'),
    nl.

% handler_shutdown(_)
%
% auxiliary function for test_shutdown

handler_shutdown(_).


% test_request_during_shutdown
%
% tests whether process_message/2 produces the correct error
% message when a request is send while the server is already
% in shutdown mode

test_request_during_shutdown :-
    expected_error(json([
                           code=number(-32600),
                           message=string('Server is already in shutdown')
                       ]), Expected),
    testmessage(string(hover), Testmessage),
    process_message(Testmessage, Reply),
    Reply == Expected,
    write('test request during shutdown: success'),
    nl.


% test_exit
%
% tests whether process_message/2 handles the 'exit'
% method correctly

test_exit :-
    testmessage(string(exit), Testmessage),
    process_message(Testmessage, Reply),
    Reply == 'exit',
    write('test exit: success'),
    nl.


% expected_result(+Result, -Expected)
%
% auxiliary function that build a successful reply

expected_result(Result, Expected) :-
    Expected = json(
        [
            jsonrpc=string('2.0'),
            id=number(1),
            result=Result
        ]
    ).

% expected_error(+Error, -Expected)
%
% auxiliary function that builds an error message

expected_error(Error, Expected) :-
    Expected = json(
        [
            jsonrpc=string('2.0'),
            id=number(1),
            error=Error
        ]
    ).

% testmessage(+Method, -Testmessage)
%
% auxiliary function that builds a testmessage

testmessage(Method, Testmessage) :-
    Testmessage = json(
        [
            jsonrpc=string('2.0'),
            id=number(1),
            method=Method,
            params=json([])
        ]
    ).

testnotification(Method, Testmessage) :-
    Testmessage = json(
        [
            jsonrpc=string('2.0'),
            method=Method,
            params=json([])
        ]
    ).
