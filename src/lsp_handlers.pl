:- module(
             lsp_handlers,
             [register_handler/2, retrieve_handler/2, delete_handler/1]
         ).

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
        format(user_error, 'Handler für ~w ist bereits registriert.~n', [Method])
    ;
        assertz(lsp_handler(Method, Handler))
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
    retract(lsp_handler(Method, _)).
