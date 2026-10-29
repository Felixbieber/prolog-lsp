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

run_tests :-
    set_log_level(0),
    run_tests_parser,
    run_tests_io,
    run_tests_handlers,
    run_tests_messages,
    write('all tests successful.').