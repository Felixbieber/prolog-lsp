:- module(
             lsp_messages,
             [process_message/2,
              build_notification/3,
              build_request/4,
              send_message_check/0]
         ).

:- use_module(library(lists)).
:- use_module('../src/lsp_handlers', [retrieve_handler/2]).
:- use_module('../src/lsp_dispatch', [dispatch_request/3, dispatch_notification/2, dispatch_response/3]).
:- use_module('../src/lsp_logging', [log_message/3]).

:- dynamic is_initialized/0.
:- dynamic is_shutdown/0.

% module for processing LSP-Messages

% ----------

% processing messages received by the client

%% process_message(+Message, -Reply)
%
% Checks whether the server has been initialized
% and calls the corresponding predicate.
%
% If Message is an exit message -> Reply is 'exit'
% If Message is a notification or a response to a
% request by the server -> Reply is 'ignore'
% Otherwise, Reply is the response to Message or
% an error message

process_message(json(Message), Reply) :-
    log_message('Processing message...~n', [], 4),
    (
        is_initialized
    ->
        handle_initialized(Message, Reply)
    ;
        handle_uninitialized(Message, Reply)
    ).

% handle_initialized(+Method, +Message, -Reply)
%
% Checks whether Message is an exit message, a shutdown
% message, or whether the server is already in shutdown.
% If Method is 'exit' -> Reply is set to 'exit'.
% If Method is 'shutdown' or is_shutdown is true
% -> handle_shutdown/3 is called.
% If Message has no method -> process_client_response/1
% is called and Reply is 'ignore'.
% In all other cases route_message/2 is called.

handle_initialized(Message, Reply) :-
    member(method=string(Method), Message),
    log_message('Message with Method ~w received.~n', [Method], 3),
    !,
    (
        Method == 'exit'
    ->
        log_message('Exit message received.~n', [], 3),
        Reply = exit
    ;
        ( is_shutdown ; Method == 'shutdown' )
    ->
        handle_shutdown(Method, Message, Reply)
    ;
        route_message(Message, Reply)
    ).
handle_initialized(Message, Reply) :-
    process_client_response(Message),
    Reply = ignore.

% handle_uninitialized(+Method, +Message, -Reply)
%
% Called for all messages until the server has been initialized.
% If Method is 'initialize', the request is processed normally
% and is_initialzied is set to true.
% If Method is 'exit', Reply is set to 'exit'.
% If Message is any other request, Reply is an error message.
% If Message is any other notification, Reply is set to 'ignore'.

handle_uninitialized(Message, Reply) :-
    (
        member(method=string(Method), Message),
        log_message('Message with Method ~w received.~n', [Method], 3)
    ->
        true
    ;
        Method = 'unknown'
    ),
    handle_uninitialized(Method, Message, Reply).
handle_uninitialized('initialize', Message, Reply) :-
    !,
    log_message('Initializing Server...~n', [], 4),
    process_request(Message, Reply),
    assertz(is_initialized).
handle_uninitialized('exit', _, Reply) :-
    !,
    log_message('Exit message received.~n', [], 3),
    Reply = exit.
handle_uninitialized(_, Message, Reply) :-
    log_message('Invalid pre-initialization message received.~n', [], 3),
    (
        member(id=number(_), Message)
    ->
        build_error(Message, -32002, 'Server has not been initialized.', Reply)
    ;
        Reply = ignore
    ).

% handle_shutdown(+Method, +Message, -Reply)
%
% if Method is 'shutdown' -> Reply is response with null
% if Method is any other method and Message is a request
% -> Reply is error message
% if Method is any other method and Message is a notification
% -> Reply is 'ignore'

handle_shutdown('shutdown', Message, Reply) :-
    !,
    log_message('Shutdown message received.~n', [], 3),
    build_response(Message, @(null), Reply),
    assertz(is_shutdown),
    delete(Message, id=number(_), Newmessage),
    route_message(Newmessage, _).
handle_shutdown(_, Message, Reply) :-
    log_message('Invalid post-shutdown message received.~n', [], 3),
    (
        member(id=number(_), Message)
    ->
        build_error(Message, -32600, 'Server is already in shutdown', Reply)
    ;
        Reply = ignore
    ).

% route_message(+Message, -Reply)
%
% checks whether Message is a request,
% a notification or a special message
% and calls the corresponding predicate

route_message(Message, Reply) :-
    log_message('routing received Message to the corresponding predicate...~n', [], 4),
    (
        member(method=string(Method), Message),
        sub_atom(Method, 0, 2, _, '$/')
    ->
        process_special_message(Message, Reply)
    ;
        member(id=number(_), Message)
    ->
        process_request(Message, Reply)
    ;
        process_notification(Message),
        Reply = ignore
    ).

% process_request(+Message, -Reply)
%
% calls the handler associated with the
% method from Message, Reply is either
% a regular response or an error message

process_request(Message, Reply) :-
    member(method=string(Method), Message),
    log_message('processing ~w request...~n', [Method], 4),
    (
        retrieve_handler(Method, Handler)
    ->
        (
            member(params=json(Params), Message)
        ->
            true
        ;
            Params = []
        ),
        (
            dispatch_request(Handler, Params, Rawreply)
        ->
            (
                Rawreply = error(Code, Errormessage)
            ->
                build_error(Message, Code, Errormessage, Reply)
            ;
                build_response(Message, Rawreply, Reply)
            )
        ;
            build_error(
                       Message,
                       -32603,
                       'Registered handler failed.',
                       Reply
                   )
        )
    ;
        build_error(
                       Message,
                       -32601,
                       'No handler registered for this method.',
                       Reply
                   )
    ).

% process_notification(+Message)
%
% calls the handler associated with the
% method from Message

process_notification(Message) :-
    member(method=string(Method), Message),
    log_message('processing ~w notification...~n', [Method], 4),
    (
        retrieve_handler(Method, Handler)
    ->
        (
            member(params=json(Params), Message)
        ->
            true
        ;
            Params = []
        ),
        dispatch_notification(Handler, Params)
    ;
        true
    ).


%% process_client_response(+Message)
%
% retrieves the handler registered for 'response',
% checks whether the client response is a result or
% an error, and then calls the dispatcher.
% The answer is dispatched either with a result()
% or an error() wrapper

process_client_response(Message) :-
    log_message('processing client response...~n', [], 4),
    (
        retrieve_handler('response', Handler)
    ->
        member(id=number(Id), Message),
        (
            member(result=Response, Message)
        ->
            dispatch_response(Handler, Id, result(Response))
        ;
            member(error=Error, Message),
            dispatch_response(Handler, Id, error(Error))
        )
    ).


% process_special_message(Message, Reply)
%
% processes messages with methods staring with $/
% if Message is a request -> Reply is an errormessage
% if Message is a notification -> Reply is 'ignore'

process_special_message(Message, Reply) :-
    log_message('processing special message...~n', [], 4),
    (
        member(id=number(_), Message)
    ->
        build_error(Message, -32601, 'No handler registered for this method.', Reply)
    ;
        Reply = ignore
    ).

% build_response(+Message, +Rawreply, -Reply)
%
% Reply is the Response to Message with
% Rawreply as the result

build_response(Message, Rawreply, Reply) :-
    member(jsonrpc=string(Version), Message),
    member(id=number(Id), Message),
    Reply = json(
        [
            jsonrpc=string(Version),
            id=number(Id),
            result=Rawreply
        ]
    ).

% build_error(+Message, +Code, +Errormessage, -Reply)
%
% Reply is an error response to Message that
% includes Code and Errormessage

build_error(Message, Code, Errormessage, Reply) :-
    member(jsonrpc=string(Version), Message),
    member(id=number(Id), Message),
    Errorresponse = json(
        [
                code=number(Code),
                message=string(Errormessage)
        ]
    ),
    Reply = json(
        [
            jsonrpc=string(Version),
            id=number(Id),
            error=Errorresponse
        ]
    ).


% ----------

% processing messages to be send to the client

%% build_notification(+Method, +Params, -Message)
%
% Message is a notification containing Method and Params

build_notification(Method, Params, Message) :-
    Message = json(
        [
            jsonrpc=string('2.0'),
            method=string(Method),
            params=json(Params)
        ]
    ).


%% build_request(+Id, +Method, +Params, -Message)
%
% Message is a request containing Id, Method and Params

build_request(Id, Method, Params, Message) :-
    Message = json(
        [
            jsonrpc=string('2.0'),
            id=number(Id),
            method=string(Method),
            params=json(Params)
        ]
    ).

% ----------

send_message_check :-
    is_initialized,
    \+ is_shutdown.