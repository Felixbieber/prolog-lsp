:- module(
             lsp_dispatch,
             [dispatch_request/3, dispatch_notification/2, dispatch_response/3]
         ).

:- use_module('../src/lsp_logging', [
                                   log_message/3
                               ]).

:- meta_predicate dispatch_request(2, ?, ?), dispatch_notification(1, ?), dispatch_response(2, ?, ?).

% module for dispatching calls to the right handlers

% ----------

%% dispatch_request(+Handler, +Params, -Reply)
%
% calls Handler with Params as a list of parameters

dispatch_request(Handler, Params, Reply) :-
    log_message('Dispatching request to ~w ...~n', [Handler], 4),
    call(Handler, Params, Reply).


%% dispatch_notification(+Handler, +Params)
%
% calls Handler with Params as a list of parameters.
% notifications don't expect a response.

dispatch_notification(Handler, Params) :-
    log_message('Dispatching notification to ~w ...~n', [Handler], 4),
    call(Handler, Params).


%% dispatch_response(+Handler, +Id, +Response)
%
% calls Handler with with Id and Response

dispatch_response(Handler, Id, Response) :-
    log_message('Dispatching response to ~w ...~n', [Handler], 4),
    call(Handler, Id, Response).