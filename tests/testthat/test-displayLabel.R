make_test_data <- function() {
    dat <- data.frame(
        SAT = c(1, 2, 3),
        SVC = c(3, 2, 1),
        check.names = FALSE
    )
    attr(dat$SAT, "jmv-desc") <- "Mức độ hài lòng"
    attr(dat$SVC, "jmv-desc") <- ""
    dat
}

make_columns_results <- function() {
    options <- jmvcore::Options$new()
    table <- jmvcore::Table$new(
        options = options,
        name = "descriptives",
        title = "Descriptives",
        columns = list(
            list(name = "stat[n]", title = "", type = "text", combineBelow = TRUE),
            list(name = "SAT[n]", title = "SAT", type = "number"),
            list(name = "SVC[n]", title = "SVC", type = "number")
        )
    )
    table$addRow(rowKey = 1, values = list(`stat[n]` = "N", `SAT[n]` = 3, `SVC[n]` = 3))

    root <- jmvcore::Group$new(options = options, name = "", title = "")
    root$add(table)
    root
}

make_rows_results <- function() {
    options <- jmvcore::Options$new()
    table <- jmvcore::Table$new(
        options = options,
        name = "descriptivesT",
        title = "Descriptives",
        columns = list(
            list(name = "vars", title = "", type = "text"),
            list(name = "n", title = "N", type = "number")
        )
    )
    table$addRow(rowKey = 1, values = list(vars = "SAT", n = 3))
    table$addRow(rowKey = 2, values = list(vars = "SVC", n = 2))

    root <- jmvcore::Group$new(options = options, name = "", title = "")
    root$add(table)
    root
}

test_that("description labels use jmv-desc and fall back to variable name", {
    dat <- make_test_data()

    labels <- DisplayLabel:::.buildLabels(c("SAT", "SVC"), dat)

    expect_identical(unname(labels[["SAT"]]), "Mức độ hài lòng")
    expect_identical(unname(labels[["SVC"]]), "SVC")
})

test_that("missing data leaves labels unchanged", {
    expect_identical(
        DisplayLabel:::.buildLabels(c("SAT"), NULL),
        c(SAT = "SAT")
    )
})

test_that("columns mode detects variables from name[stat] column names", {
    root <- make_columns_results()
    table <- root$items[["descriptives"]]

    expect_setequal(
        DisplayLabel:::.tableVariables(table, make_test_data()),
        c("SAT", "SVC")
    )
})

test_that("clone follows the native table and replaces variable titles", {
    root <- make_columns_results()
    data <- make_test_data()
    options <- jmvcore::Options$new()

    pairs <- DisplayLabel:::.createDescriptionTables(root, options, data)
    expect_length(pairs, 1)
    expect_identical(
        names(root$items),
        c("descriptives", "displayLabel_descriptives")
    )

    DisplayLabel:::.syncDescriptionTables(pairs, data)

    clone <- root$items[["displayLabel_descriptives"]]
    native <- root$items[["descriptives"]]

    expect_identical(clone$columns[[2]]$title, "Mức độ hài lòng")
    expect_identical(clone$columns[[3]]$title, "SVC")
    expect_equal(clone$asDF[[2]], 3)

    # The native table is not modified.
    expect_identical(native$columns[[2]]$title, "SAT")
    expect_identical(native$columns[[3]]$title, "SVC")
})

test_that("rows mode replaces the vars column values", {
    root <- make_rows_results()
    data <- make_test_data()
    options <- jmvcore::Options$new()
    table <- root$items[["descriptivesT"]]

    expect_setequal(DisplayLabel:::.tableVariables(table, data), c("SAT", "SVC"))

    pairs <- DisplayLabel:::.createDescriptionTables(root, options, data)
    DisplayLabel:::.syncDescriptionTables(pairs, data)

    clone <- root$items[["displayLabel_descriptivesT"]]
    expect_identical(
        as.character(clone$asDF[["vars"]]),
        c("Mức độ hài lòng", "SVC")
    )
})

test_that("rerunning reuses the existing clone instead of duplicating it", {
    root <- make_columns_results()
    data <- make_test_data()
    options <- jmvcore::Options$new()

    first <- DisplayLabel:::.createDescriptionTables(root, options, data)
    DisplayLabel:::.syncDescriptionTables(first, data)

    second <- DisplayLabel:::.createDescriptionTables(root, options, data)
    DisplayLabel:::.syncDescriptionTables(second, data)

    expect_length(second, 1)
    expect_identical(
        names(root$items),
        c("descriptives", "displayLabel_descriptives")
    )
    expect_equal(root$items[["displayLabel_descriptives"]]$rowCount, 1)
})

make_responses_results <- function(varTitle = "Options") {
    options <- jmvcore::Options$new()
    table <- jmvcore::Table$new(
        options = options,
        name = "responses",
        title = "Frequencies",
        columns = list(
            list(name = "var", title = varTitle, type = "text"),
            list(name = "freq", title = "Counts", type = "integer")
        )
    )
    table$addRow(rowKey = "1", values = list(var = "SAT", freq = 3))
    table$addRow(rowKey = "2", values = list(var = "SVC", freq = 2))
    table$addRow(rowKey = ".total", values = list(var = "Total", freq = 5))

    root <- jmvcore::Group$new(options = options, name = "", title = "")
    root$add(table)
    root$add(jmvcore::Image$new(options = options, name = "plot",
                                title = "Frequency Plot"))
    root
}

test_that("multiple-response tables are cloned after the native table", {
    root <- make_responses_results()
    data <- make_test_data()
    options <- jmvcore::Options$new()

    pairs <- DisplayLabel:::.createForTarget(root, options, data, "responses")
    expect_length(pairs, 1)
    expect_identical(
        names(root$items),
        c("responses", "displayLabel_responses", "plot")
    )

    DisplayLabel:::.syncDescriptionTables(pairs, data)

    clone <- root$items[["displayLabel_responses"]]
    expect_identical(
        as.character(clone$asDF[["var"]]),
        c("Mức độ hài lòng", "SVC", "Total")
    )
    expect_identical(as.numeric(clone$asDF[["freq"]]), c(3, 2, 5))
    expect_true(clone$visible)
})

test_that("the multiple-response variable column title uses the description", {
    root <- make_responses_results(varTitle = "SAT")
    data <- make_test_data()
    options <- jmvcore::Options$new()

    pairs <- DisplayLabel:::.createForTarget(root, options, data, "responses")
    DisplayLabel:::.syncDescriptionTables(pairs, data)

    clone <- root$items[["displayLabel_responses"]]
    expect_identical(clone$getColumn("var")$title, "Mức độ hài lòng")
})

test_that("crosstab group super-titles use the description", {
    options <- jmvcore::Options$new()
    table <- jmvcore::Table$new(
        options = options,
        name = "crosstab",
        title = "Crosstab",
        columns = list(
            list(name = "var", title = "Options", type = "text"),
            list(name = ".G.A", title = "A", type = "integer",
                 superTitle = "grp"),
            list(name = ".G.B", title = "B", type = "integer",
                 superTitle = "grp")
        )
    )
    table$addRow(rowKey = "1", values = list(var = "SAT", `.G.A` = 2,
                                             `.G.B` = 1))
    table$addRow(rowKey = ".total", values = list(var = "Total",
                                                  `.G.A` = 2, `.G.B` = 1))

    root <- jmvcore::Group$new(options = options, name = "", title = "")
    root$add(table)
    root$add(jmvcore::Image$new(options = options, name = "plot",
                                title = "Plots"))

    data <- data.frame(SAT = 1, grp = 1, check.names = FALSE)
    attr(data$SAT, "jmv-desc") <- "Mức độ hài lòng"
    attr(data$grp, "jmv-desc") <- "Nhóm"

    pairs <- DisplayLabel:::.createForTarget(root, options, data, "crosstab")
    DisplayLabel:::.syncDescriptionTables(pairs, data)

    clone <- root$items[["displayLabel_crosstab"]]
    expect_identical(clone$getColumn(".G.A")$superTitle, "Nhóm")
    expect_identical(clone$getColumn(".G.B")$superTitle, "Nhóm")
    expect_identical(
        as.character(clone$asDF[["var"]]),
        c("Mức độ hài lòng", "Total")
    )
})

test_that("empty native tables keep the clone hidden", {
    options <- jmvcore::Options$new()
    table <- jmvcore::Table$new(
        options = options,
        name = "responses",
        title = "Frequencies",
        columns = list(
            list(name = "var", title = "Options", type = "text"),
            list(name = "freq", title = "Counts", type = "integer")
        )
    )

    root <- jmvcore::Group$new(options = options, name = "", title = "")
    root$add(table)

    pairs <- DisplayLabel:::.createForTarget(root, options, make_test_data(),
                                             "responses")
    DisplayLabel:::.syncDescriptionTables(pairs, make_test_data())

    clone <- root$items[["displayLabel_responses"]]
    expect_false(clone$visible)
    expect_equal(clone$rowCount, 0)
})
