:- use_module('../test/test_handlers', [
                                run_tests_handlers/0
                            ]).

:- use_module('../test/test_io', [
                                run_tests_io/0
                            ]).

:- use_module('../test/test_jsonparser', [
                                run_tests_parser/0
                            ]).

:- use_module('../test/test_messages', [
                                run_tests_messages/0
                            ]).

:- use_module('../src/lsp_logging', [
                                   set_log_level/1
                               ]).

:- use_module('../test/test_documents', [
                                   run_tests_documents/0
                               ]).

run_tests :-
    retractall(lsp_messages:is_initialized),
    retractall(lsp_messages:is_shutdown),
    retractall(lsp_documents:document_sync_enabled),
    retractall(lsp_documents:open_document(_,_,_)),
    set_log_level(0),
    run_tests_parser,
    %run_tests_io,
    run_tests_handlers,
    run_tests_messages,
    run_tests_documents,
    write('all tests successful.').