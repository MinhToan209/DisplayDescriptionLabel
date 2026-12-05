test_that("the addon scope covers Descriptives and the vijPlots multiple-response analyses", {
    yaml <- paste(readLines(test_path("..", "..", "jamovi", "0000.yaml"), warn = FALSE), collapse = "\n")

    expect_match(yaml, "version: 1\\.0\\.2")
    expect_match(yaml, "addonFor: jmv::descriptives")
    expect_match(yaml, "addonFor: vijPlots::mrfrequencies")
    expect_match(yaml, "addonFor: vijPlots::mrcrosstabs")
    expect_false(grepl("addonFor: jmv::ttest", yaml))
    expect_false(grepl("addonFor: jmv::anova", yaml))
    expect_false(grepl("addonFor: jmv::linReg", yaml))
    expect_false(grepl("addonFor: jmv::ancova", yaml))
})

test_that("no additional analysis UI or controls are declared", {
    expect_length(list.files(test_path("..", "..", "jamovi"), pattern = "\\.(a|r|u)\\.yaml$"), 0)

    yaml <- paste(readLines(test_path("..", "..", "jamovi", "0000.yaml"), warn = FALSE), collapse = "\n")
    expect_false(grepl("type:\\s*(Variable|Variables|String|Bool|Action)", yaml))
})

test_that("the package version is 1.0.2", {
    description <- readLines(test_path("..", "..", "DESCRIPTION"), warn = FALSE)
    expect_true(any(grepl("^Version: 1\\.0\\.2$", description)))
})
