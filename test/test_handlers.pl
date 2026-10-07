:- module(
             test_handlers,
             [run_tests_handlers/0]
         ).

:- use_module('../src/lsp_handlers', [
                                register_handler/2,
                                retrieve_handler/2,
                                delete_handler/1
                            ]).

% tests for lsp_handlers.pl

%% run_tests_handlers
%
% run tests for all predicates from the lsp_handlers-module

run_tests_handlers :-
    test_register_retrieve,
    test_delete,
    write('all handler tests successful.'),
    nl,
    nl.


% test_register_retrieve
%
% tests the register_handler/2 and retrieve_handler/2 predicates

test_register_retrieve :-
    register_handler(testhover, hoverhandler),
    retrieve_handler(testhover, Handler),
    Handler == test_handlers:hoverhandler,
    write('test_register: success'),
    nl.


% test_delete
%
% tests the delete_handler/1 predicates
 
test_delete :-
    delete_handler(testhover),
    (
        retrieve_handler(testhover, _)
    ->
        fail
    ;
        write('test_delete: success'),
        nl
    ).
