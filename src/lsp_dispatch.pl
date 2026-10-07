:- module(
             lsp_dispatch,
             [dispatch_request/3, dispatch_notification/2]
         ).

:- meta_predicate dispatch_request(2, ?, ?), dispatch_notification(1, ?).

% module for dispatching calls to the right handlers

% ----------

%% dispatch_request(+Handler, +Params, -Reply)
%
% calls Handler with Params as a list of parameters

dispatch_request(Handler, Params, Reply) :-
    call(Handler, Params, Reply).


%% dispatch_notification(+Handler, +Params)
%
% calls Handler with Params as a list of parameters.
% notifications don't expect a response.

dispatch_notification(Handler, Params) :-
    call(Handler, Params).