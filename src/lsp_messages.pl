:- module(
             lsp_messages,
             [process_message/2]
         ).

:- use_module(library(lists)).
:- use_module('../src/lsp_handlers', [retrieve_handler/2]).
:- use_module('../src/lsp_dispatch', [dispatch_request/3, dispatch_notification/2]).

% module for processing LSP-Messages

% ----------

%% process_message(+Message, -Reply)
%
% checks whether Message is a request or
% a notification and calls the corresponding
% predicate.

process_message(json(Message), Reply) :-
    (
        member(id=number(_), Message)
    ->
        process_request(Message, Reply)
    ;
        process_notification(Message),
        Reply = none
    ).

% process_request(+Message, -Reply)
%
% calls the handler associated with the
% method from Message, Reply is either
% a regular response or an error message

process_request(Message, Reply) :-
    member(method=string(Method), Message),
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
            build_response(Message, Rawreply, Reply)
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
    retrieve_handler(Method, Handler),
    member(params=json(Params), Message),
    dispatch_notification(Handler, Params).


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
