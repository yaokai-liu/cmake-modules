include_guard(GLOBAL)

function(generate_grammar)
    set(options "")
    set(oneValueArgs
            AUTOMATON_DIR
            GENERATED_DIR
            TEMPLATE_DIR
            AUTOMATON_GEN_DIR
            SOURCE_GEN_DIR
            WORKING_DIR
    )
    set(multiValueArgs GRAMMARS)
    cmake_parse_arguments(ARG "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    find_package(Python 3.8 REQUIRED COMPONENTS Interpreter)

    if(NOT ARG_WORKING_DIR)
        set(ARG_WORKING_DIR "${CMAKE_CURRENT_SOURCE_DIR}")
    endif()
    if(NOT ARG_AUTOMATON_DIR)
        set(ARG_AUTOMATON_DIR "${ARG_WORKING_DIR}/json")
    endif()
    if(NOT ARG_GENERATED_DIR)
        set(ARG_GENERATED_DIR "${ARG_WORKING_DIR}/grammar/generated")
    endif()
    if(NOT ARG_TEMPLATE_DIR)
        set(ARG_TEMPLATE_DIR "${ARG_WORKING_DIR}/template")
    endif()
    if(NOT ARG_AUTOMATON_GEN_DIR)
        set(ARG_AUTOMATON_GEN_DIR "${ARG_WORKING_DIR}/liu-${PROJECT_NAME}")
    endif()
    if(NOT ARG_SOURCE_GEN_DIR)
        set(ARG_SOURCE_GEN_DIR "${ARG_WORKING_DIR}/xnf-json2C")
    endif()

    if(NOT ARG_GRAMMARS)
        message(FATAL_ERROR "generate_grammar: no GRAMMARS given")
    endif()

    foreach(GRAMMAR_TRIPLE IN LISTS ARG_GRAMMARS)
        string(REGEX MATCH "^([^:]+):([^:]+):(.+)$" _MATCH "${GRAMMAR_TRIPLE}")
        if(NOT _MATCH)
            message(FATAL_ERROR "Grammar descriptor error: '${GRAMMAR_TRIPLE}', expect 'file.xnf:Entry:Envs'")
        endif()

        set(GRAMMAR_FILE "${CMAKE_MATCH_1}")
        set(GRAMMAR_ENTRY "${CMAKE_MATCH_2}")
        set(GRAMMAR_ENVS "${CMAKE_MATCH_3}")
        get_filename_component(GRAMMAR_NAME "${GRAMMAR_FILE}" NAME_WE)

        file(MAKE_DIRECTORY "${ARG_AUTOMATON_DIR}/${GRAMMAR_NAME}")
        file(MAKE_DIRECTORY "${ARG_GENERATED_DIR}/${GRAMMAR_NAME}")

        execute_process(
                COMMAND "${Python_EXECUTABLE}"
                "${ARG_AUTOMATON_GEN_DIR}/generate.py"
                "${ARG_AUTOMATON_GEN_DIR}/${GRAMMAR_FILE}"
                "${GRAMMAR_ENTRY}"
                "--environments=${GRAMMAR_ENVS}"
                "--output-directory=${ARG_AUTOMATON_DIR}/${GRAMMAR_NAME}"
                RESULT_VARIABLE GEN_RESULT
                OUTPUT_VARIABLE GEN_OUTPUT
                ERROR_VARIABLE GEN_ERROR
                OUTPUT_STRIP_TRAILING_WHITESPACE
                WORKING_DIRECTORY "${ARG_WORKING_DIR}"
        )

        if(NOT "${GEN_OUTPUT}" STREQUAL "")
            message(STATUS "[${GRAMMAR_NAME} Automaton] ${GEN_OUTPUT}")
        endif()
        if(NOT GEN_RESULT EQUAL 0 OR NOT "${GEN_ERROR}" STREQUAL "")
            message(FATAL_ERROR "[${GRAMMAR_NAME} Automaton Error] ${GEN_ERROR}")
        endif()
    endforeach()

    execute_process(
            COMMAND "${Python_EXECUTABLE}"
            "${ARG_SOURCE_GEN_DIR}/codegen.py"
            "${ARG_AUTOMATON_DIR}"
            "${ARG_TEMPLATE_DIR}"
            "${ARG_GENERATED_DIR}"
            "${GRAMMAR_ENTRY}"
            RESULT_VARIABLE CODEGEN_RESULT
            OUTPUT_VARIABLE CODEGEN_OUTPUT
            ERROR_VARIABLE CODEGEN_ERROR
            OUTPUT_STRIP_TRAILING_WHITESPACE
            WORKING_DIRECTORY "${ARG_WORKING_DIR}"
    )

    if(NOT "${CODEGEN_OUTPUT}" STREQUAL "")
        message(STATUS "[Codegen] ${CODEGEN_OUTPUT}")
    endif()
    if(NOT CODEGEN_RESULT EQUAL 0 OR NOT "${CODEGEN_ERROR}" STREQUAL "")
        message(FATAL_ERROR "[Codegen Error] ${CODEGEN_ERROR}")
    endif()
endfunction()
