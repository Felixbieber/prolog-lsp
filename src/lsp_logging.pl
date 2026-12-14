:- module(
             lsp_logging,
             [log_message/3, set_log_level/1, activate_client_loging/0]
         ).

:- use_module('../src/lsp_messages', [
                                   build_notification/3
                               ]).

:- use_module('../src/lsp_io', [
                                   send_message/1
                               ]).

:- use_module(library(codesio), [format_to_codes/3]).

% log_level decides which log messages will be sent to the client
% default value is 3 (Info)
:- dynamic log_level/1.

% dynamic predicate that ensures that logs are only sent to the
% client after the server has started
:- dynamic client_logging/0.

% module for logging

% ----------

%% log_message(+Message, +Args, +Level)
%
% Creates a log message out of Message and Args.
% If Level is within the set log level, the message
% is sent to the client as well.
% If no log level has been set it defaults to 3.

log_message(Message, Args, Level) :-
    format(user_error, '[LSP LOG] ', []),
    format(user_error, Message, Args),
    nl(user_error),
    (
        log_level(Value)
    ->
        Current = Value
    ;
        % the default log level is 3
        Current = 3
    ),
    (
        Level =< Current
    ->
        send_log(Message, Args, Level)
    ;
        true
    ).

% send_log(+Message, +Args, +Level)
%
% Sends a log message containing Message, Args
% and Level to the client via window/logMessage

send_log(Message, Args, Level) :-
    (
        client_logging
    ->
        format_to_codes(Message, Args, Codes),
        atom_codes(Messagetext, Codes),
        build_notification(
            'window/logMessage',
            [
                type=number(Level),
                message=string(Messagetext)
            ],
            Logmessage
        ),
        send_message(Logmessage)
    ;
        true
    ).

%% set_log_level(+Level)
%
% Sets the current log level to Level.
% Only messages within the current level are
% sent to the client.
% Levels are:
% 0 - None
% 1 - Error
% 2 - Warning
% 3 - Info (Default)
% 4 - Log
% 5 - log messages that can not be sent to the client
% to prevent infinite loops

set_log_level(Level) :-
    Levels = [0,1,2,3,4],
    (
        member(Level, Levels)
    ->
        retractall(log_level(_)),
        assertz(log_level(Level))
    ;
        true
    ).

%% activate_client_logging
%
% activates log messages being sent to the client

activate_client_loging :-
    assert(client_logging).
