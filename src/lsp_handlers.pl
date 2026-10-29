:- module(
             lsp_handlers,
             [register_handler/2, retrieve_handler/2, delete_handler/1]
         ).

:- use_module('../src/lsp_logging', [
                                   log_message/3
                               ]).

:- dynamic lsp_handler/2.

% ensures that the handler is called from the correct module
:- meta_predicate register_handler(?, :).

% module for managing handlers

% ----------

%% register_handler(+Method, +Handler)
%
% registers Handler as the predicate to
% call for Method

register_handler(Method, Handler) :-
    (
        lsp_handler(Method, _)
    ->
        log_message('Handler for ~w is already registered.~n', [Method], 3)
    ;
        assertz(lsp_handler(Method, Handler)),
        log_message('Predicate ~w registered as handler for Method ~w.~n', [Handler, Method], 3)
    ).


%% retrieve_method(+Method, -Handler)
% 
% retrieves the Handler associated with Method

retrieve_handler(Method, Handler) :-
    lsp_handler(Method, Handler).
    

%% delete_handler(+Method)
% 
% deletes the Handler associated with Method

delete_handler(Method) :-
    (
        retract(lsp_handler(Method, _))
    ->
        log_message('Handler for method ~w removed.~n', [Method], 3)
    ;
        log_message('No handler registered for method ~w.~n', [Method], 3)
    ).
