#' Create and synchronize a Descriptives table using variable descriptions
#'
#' Native jamovi tables are left untouched. A copy is created by the addon and
#' its variable labels are replaced with the `jmv-desc` attributes from `data`.
#' Variables without a description keep their original name.
#'
#' @param results A native jamovi results tree.
#' @param data The analysis data.
#' @param options Addon options used to construct dynamic tables.
#' @return A list of source/description table pairs.
#' @export
displayLabel <- function(results, data = NULL, options = NULL) {
    pairs <- .createDescriptionTables(results, options, data)
    .syncDescriptionTables(pairs, data)
    pairs
}

.createDescriptionTables <- function(results, options, data = NULL) {
    if (is.null(results))
        return(list())

    sources <- list()
    .walkWithParent(results, NULL, function(item, parent) {
        if (inherits(item, "Table") &&
                !.isDescriptionClone(item) &&
                .isDescriptionTable(item, data))
            sources[[length(sources) + 1L]] <<- list(table = item, parent = parent)
    })

    if (length(sources) == 0)
        return(list())

    pairs <- list()
    for (i in seq_along(sources)) {
        source <- sources[[i]]$table
        parent <- sources[[i]]$parent
        if (is.null(parent))
            next

        sourceName <- .asText(tryCatch(source$name, error = function(e) NULL))
        if (!nzchar(sourceName))
            sourceName <- paste0("table", i)

        # One stable clone per source table: reuse it if it already exists so
        # repeated lifecycle calls can never accumulate duplicates.
        cloneName <- paste0("displayLabel_", sourceName)
        existing <- if (cloneName %in% .childNames(parent))
            tryCatch(parent$get(cloneName), error = function(e) NULL)
        else
            NULL

        if (!is.null(existing)) {
            pairs[[length(pairs) + 1L]] <- list(source = source, clone = existing)
            .syncCloneVisibility(source, existing)
            next
        }

        clone <- .newDescriptionTable(source, options, sourceName)
        if (is.null(clone))
            next

        # Keep the native table in place and insert the copy right after it.
        .insertAfter(parent, source, clone)
        .syncCloneVisibility(source, clone)

        pairs[[length(pairs) + 1L]] <- list(source = source, clone = clone)
    }

    pairs
}

.createForTarget <- function(results, options, data, sourceName = NULL) {
    if (is.null(results))
        return(list())

    if (is.null(sourceName))
        return(.createDescriptionTables(results, options, data))

    found <- .findTableByName(results, sourceName)
    if (is.null(found) || is.null(found$parent))
        return(list())

    source <- found$table
    parent <- found$parent
    cloneName <- paste0("displayLabel_", sourceName)
    existing <- if (cloneName %in% .childNames(parent))
        tryCatch(parent$get(cloneName), error = function(e) NULL)
    else
        NULL

    if (!is.null(existing)) {
        .syncCloneVisibility(source, existing)
        return(list(list(source = source, clone = existing)))
    }
    clone <- .newDescriptionTable(source, options, sourceName)
    if (is.null(clone))
        return(list())

    .insertAfter(parent, source, clone)
    .syncCloneVisibility(source, clone)
    list(list(source = source, clone = clone))
}

.findTableByName <- function(results, name) {
    found <- NULL
    .walkWithParent(results, NULL, function(item, parent) {
        if (is.null(found) && inherits(item, "Table") &&
                !.isDescriptionClone(item) &&
                identical(.asText(tryCatch(item$name,
                                           error = function(e) NULL)),
                          name))
            found <<- list(table = item, parent = parent)
    })
    found
}

.syncDescriptionTables <- function(pairs, data) {
    if (length(pairs) == 0)
        return(invisible(NULL))

    for (pair in pairs) {
        source <- pair$source
        clone <- pair$clone
        frame <- .tableData(source)

        # Mirror the native table's column titles and notes first, then replace
        # the displayed variable names with their descriptions.
        .syncColumnTitles(source, clone)
        .copyNotes(source, clone)
        .copyTable(source, clone, frame)

        variables <- unique(c(
            .tableVariables(source, data),
            .displayedVariableNames(source)
        ))
        .applyDescriptionLabels(
            clone,
            frame,
            .buildLabels(variables, data)
        )

        .syncCloneVisibility(source, clone)
    }

    invisible(NULL)
}

.syncCloneVisibility <- function(source, clone) {
    rows <- tryCatch(source$rowCount, error = function(e) 0)
    visible <- tryCatch(isTRUE(source$visible), error = function(e) TRUE)

    tryCatch(clone$setVisible(visible && rows > 0),
             error = function(e) NULL)

    invisible(NULL)
}

.displayedVariableNames <- function(table) {
    found <- character(0)

    title <- .variableColumnTitle(table)
    if (nzchar(title))
        found <- c(found, title)

    columns <- tryCatch(table$columns, error = function(e) NULL)
    if (is.list(columns)) {
        for (column in columns) {
            superTitle <- .asText(tryCatch(column$superTitle,
                                           error = function(e) NULL))
            if (nzchar(superTitle))
                found <- c(found, superTitle)
        }
    }

    unique(found)
}

.syncColumnTitles <- function(source, clone) {
    sourceColumns <- tryCatch(source$columns, error = function(e) NULL)
    cloneColumns <- tryCatch(clone$columns, error = function(e) NULL)
    if (!is.list(sourceColumns) || !is.list(cloneColumns))
        return(invisible(NULL))

    for (name in intersect(names(sourceColumns), names(cloneColumns))) {
        sourceColumn <- sourceColumns[[name]]
        cloneColumn <- cloneColumns[[name]]

        title <- .asText(tryCatch(sourceColumn$title,
                                  error = function(e) NULL))
        if (nzchar(title))
            tryCatch(cloneColumn$setTitle(title), error = function(e) NULL)

        superTitle <- .asText(tryCatch(sourceColumn$superTitle,
                                       error = function(e) NULL))
        if (nzchar(superTitle))
            tryCatch(cloneColumn$setSuperTitle(superTitle),
                     error = function(e) NULL)
    }

    invisible(NULL)
}

.copyNotes <- function(source, clone) {
    notes <- tryCatch(source$notes, error = function(e) NULL)
    if (!is.list(notes) || length(notes) == 0)
        return(invisible(NULL))

    for (note in notes) {
        key <- .asText(tryCatch(note$key, error = function(e) NULL))
        text <- .asText(tryCatch(note$note, error = function(e) NULL))
        if (!nzchar(key) || !nzchar(text))
            next
        init <- tryCatch(isTRUE(note$init), error = function(e) FALSE)
        tryCatch(clone$setNote(key, text, init = init),
                 error = function(e) NULL)
    }

    invisible(NULL)
}

.isDescriptionTable <- function(table, data) {
    if (is.null(data))
        return(FALSE)

    variables <- .tableVariables(table, data)
    length(variables) > 0
}

.isDescriptionClone <- function(table) {
    name <- .asText(tryCatch(table$name, error = function(e) NULL))
    substr(name, 1L, 13L) == "displayLabel_"
}

.tableVariables <- function(table, data) {
    if (is.null(data) || length(data) == 0)
        return(character(0))

    frame <- .tableData(table)
    if (is.null(frame) || !is.data.frame(frame))
        return(character(0))

    dataNames <- names(data)
    found <- character(0)

    # Rows mode (Descriptives T and multiple-response tables put the variable
    # name in the `vars`/`var` column).
    for (column in c("vars", "var"))
        if (column %in% names(frame))
            found <- c(found, as.character(frame[[column]]))

    # Columns mode (variable names appear as `SAT[mean]` column names).
    found <- c(found, .baseName(names(frame)))

    found <- found[found %in% dataNames]
    unique(found)
}

.newDescriptionTable <- function(source, options, sourceName) {
    columns <- tryCatch(source$columns, error = function(e) NULL)
    if (!is.list(columns) || length(columns) == 0)
        return(NULL)

    definitions <- lapply(columns, .columnDefinition)
    definitions <- definitions[!vapply(definitions, is.null, logical(1))]
    if (length(definitions) == 0)
        return(NULL)

    title <- .asText(tryCatch(source$title, error = function(e) NULL))
    if (!nzchar(title))
        title <- sourceName

    tryCatch(
        jmvcore::Table$new(
            options = options,
            name = paste0("displayLabel_", sourceName),
            title = paste0(title, " (Variable descriptions)"),
            columns = definitions
        ),
        error = function(e) NULL
    )
}

.columnDefinition <- function(column) {
    name <- .asText(tryCatch(column$name, error = function(e) NULL))
    if (!nzchar(name))
        return(NULL)

    definition <- list(name = name)
    for (field in c("title", "superTitle", "visible", "content", "type",
                    "format", "combineBelow")) {
        value <- tryCatch(column[[field]], error = function(e) NULL)
        if (!is.null(value))
            definition[[field]] <- value
    }
    definition
}

.tableData <- function(table) {
    columns <- tryCatch(table$columns, error = function(e) NULL)
    if (!is.list(columns) || length(columns) == 0)
        return(NULL)

    rows <- tryCatch(table$getRows(), error = function(e) NULL)
    if (is.null(rows))
        return(NULL)

    names <- names(columns)
    if (length(rows) == 0) {
        frame <- lapply(names, function(name) character(0))
        names(frame) <- names
        return(as.data.frame(frame, stringsAsFactors = FALSE,
                             check.names = FALSE))
    }

    frame <- lapply(names, function(name) {
        values <- lapply(rows, function(row) {
            value <- row[[name]]
            if (inherits(value, "Cell"))
                value <- tryCatch(value$value, error = function(e) NULL)
            value
        })
        if (all(vapply(values, is.null, logical(1))))
            return(rep(NA, length(rows)))
        unlist(values, recursive = FALSE, use.names = FALSE)
    })
    names(frame) <- names

    tryCatch(as.data.frame(frame, stringsAsFactors = FALSE,
                           check.names = FALSE),
             error = function(e) NULL)
}

.copyTable <- function(source, clone, frame = NULL) {
    if (is.null(frame))
        frame <- .tableData(source)
    if (is.null(frame) || !is.data.frame(frame))
        return(invisible(NULL))

    tryCatch(clone$deleteRows(), error = function(e) NULL)

    keys <- tryCatch(unlist(source$rowKeys, recursive = FALSE),
                     error = function(e) NULL)
    if (is.null(keys) || length(keys) != nrow(frame) ||
            anyDuplicated(keys))
        keys <- as.character(seq_len(nrow(frame)))

    for (i in seq_len(nrow(frame))) {
        values <- as.list(frame[i, , drop = FALSE])
        values <- lapply(values, function(value) {
            if (length(value) == 0L)
                return(NA)
            if (is.factor(value))
                return(as.character(value[[1]]))
            value[[1]]
        })
        names(values) <- names(frame)

        tryCatch(clone$addRow(rowKey = keys[[i]], values = values),
                 error = function(e) NULL)
    }

    invisible(NULL)
}

.applyDescriptionLabels <- function(table, frame, labels) {
    if (length(labels) == 0)
        return(invisible(NULL))

    # Rows mode: replace the displayed variable name in `vars`/`var`.
    if (!is.null(frame) && is.data.frame(frame)) {
        for (column in c("vars", "var")) {
            if (!column %in% names(frame))
                next
            values <- as.character(frame[[column]])
            for (i in seq_along(values)) {
                label <- .labelFor(labels, values[[i]])
                if (!is.null(label))
                    tryCatch(table$setCell(rowNo = i, col = column,
                                           value = label),
                             error = function(e) NULL)
            }
        }
    }

    columns <- tryCatch(table$columns, error = function(e) NULL)
    if (is.list(columns)) {
        for (column in columns) {
            name <- .asText(tryCatch(column$name, error = function(e) NULL))
            if (!nzchar(name))
                next

            # Grouping variables are shown as column super-titles (e.g. the
            # crosstab's group variable): replace them too.
            superTitle <- .asText(tryCatch(column$superTitle,
                                           error = function(e) NULL))
            if (nzchar(superTitle)) {
                label <- .labelFor(labels, superTitle)
                if (!is.null(label))
                    tryCatch(column$setSuperTitle(label),
                             error = function(e) NULL)
            }

            # The multiple-response variable column is titled with the
            # multi-valued variable name (one-variable mode): relabel it too.
            if (name %in% c("vars", "var")) {
                title <- .asText(tryCatch(column$title,
                                          error = function(e) NULL))
                label <- .labelFor(labels, title)
                if (!is.null(label))
                    tryCatch(column$setTitle(label), error = function(e) NULL)
                next
            }

            # Columns mode: `SAT[mean]` style columns get the description.
            label <- .labelFor(labels, .baseName(name))
            if (!is.null(label))
                tryCatch(column$setTitle(label), error = function(e) NULL)
        }
    }

    invisible(NULL)
}

.variableColumnTitle <- function(table) {
    for (name in c("vars", "var")) {
        column <- tryCatch(table$getColumn(name), error = function(e) NULL)
        if (!is.null(column))
            return(.asText(tryCatch(column$title,
                                    error = function(e) NULL)))
    }
    ""
}

.labelFor <- function(labels, variable) {
    if (is.null(variable) || length(variable) == 0 || is.na(variable[[1]]))
        return(NULL)
    variable <- as.character(variable[[1]])
    if (!nzchar(variable) || !variable %in% names(labels))
        return(NULL)
    unname(labels[[variable]])
}

.buildLabels <- function(variables, data) {
    labels <- setNames(variables, variables)
    if (is.null(data) || length(variables) == 0)
        return(labels)

    for (variable in variables) {
        if (!variable %in% names(data))
            next
        description <- .asText(attr(data[[variable]], "jmv-desc"))
        if (nzchar(description))
            labels[[variable]] <- description
    }

    labels
}

.walkWithParent <- function(node, parent, fn) {
    fn(node, parent)
    for (child in .children(node))
        if (!is.null(child))
            .walkWithParent(child, node, fn)
    invisible(NULL)
}

.children <- function(node) {
    if (!inherits(node, "Group") && !inherits(node, "Array"))
        return(list())
    items <- tryCatch(node$items, error = function(e) NULL)
    if (is.list(items)) items else list()
}

.childNames <- function(node) {
    items <- .children(node)
    if (length(items) == 0)
        return(character(0))
    names(items)
}

.childIndex <- function(parent, child) {
    items <- .children(parent)
    if (length(items) == 0)
        return(NULL)
    index <- match(TRUE, vapply(items, function(item) identical(item, child),
                                logical(1)))
    if (is.na(index)) NULL else index
}

.insertAfter <- function(parent, source, clone) {
    items <- .children(parent)
    index <- .childIndex(parent, source)

    # Group$insert() cannot append (index == length + 1), so append explicitly.
    if (is.null(index) || index >= length(items))
        parent$add(clone)
    else
        parent$insert(index + 1L, clone)

    invisible(NULL)
}

.baseName <- function(name) {
    sub("\\[.*$", "", name)
}

.asText <- function(value) {
    if (is.null(value) || length(value) == 0 || is.na(value[[1]]))
        return("")
    as.character(value[[1]])
}
