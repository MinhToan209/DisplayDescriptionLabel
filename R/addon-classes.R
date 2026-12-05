# Add-on analysis classes for native analyses that need description-labelled
# copies. Addons have no statistical options and never change native results.

.makeAddonOptions <- function(className, analysisName) {
    R6::R6Class(
        className,
        inherit = jmvcore::Options,
        public = list(
            initialize = function(...) {
                super$initialize(
                    package = "DisplayLabel",
                    name = analysisName,
                    requiresData = FALSE,
                    ...
                )
            }
        )
    )
}

.makeAddonBase <- function(className, analysisName, resultsClass) {
    R6::R6Class(
        className,
        inherit = jmvcore::Analysis,
        public = list(
            initialize = function(options, data = NULL, datasetId = "",
                                  analysisId = "", revision = 0) {
                super$initialize(
                    package = "DisplayLabel",
                    name = analysisName,
                    version = c(1, 0, 2),
                    options = options,
                    results = resultsClass$new(options = options),
                    data = data,
                    datasetId = datasetId,
                    analysisId = analysisId,
                    revision = revision,
                    pause = NULL,
                    completeWhenFilled = FALSE,
                    requiresMissings = FALSE
                )
            }
        )
    )
}

.makeAddonResults <- function(className, analysisName) {
    R6::R6Class(
        className,
        inherit = jmvcore::Group,
        public = list(
            initialize = function(options) {
                super$initialize(
                    options = options,
                    name = "",
                    title = analysisName
                )
            }
        )
    )
}

.registerOneAddon <- function(ns, analysisName, sourceName) {
    resultsName <- paste0(analysisName, "Results")
    baseName <- paste0(analysisName, "Base")
    optionsName <- paste0(analysisName, "Options")
    className <- paste0(analysisName, "Class")

    assign(resultsName, .makeAddonResults(resultsName, analysisName), envir = ns)
    assign(optionsName, .makeAddonOptions(optionsName, analysisName), envir = ns)
    assign(baseName, .makeAddonBase(baseName, analysisName,
                                    get(resultsName, envir = ns)), envir = ns)

    addonClass <- local({
        targetName <- sourceName

        R6::R6Class(
            className,
            inherit = get(baseName, envir = ns),
            private = list(
                .descriptionPairs = list(),
                .init = function() {
                    target <- if (!is.null(self$parent)) self$parent else self
                    if (!is.null(target$results)) {
                        private$.descriptionPairs <- .createForTarget(
                            target$results, target$options, target$data,
                            targetName)
                    }
                },
                .run = function() {
                    target <- if (!is.null(self$parent)) self$parent else self
                    if (is.null(target$results))
                        return()
                    if (length(private$.descriptionPairs) == 0)
                        private$.descriptionPairs <- .createForTarget(
                            target$results, target$options, target$data,
                            targetName)
                    .syncDescriptionTables(private$.descriptionPairs,
                                           target$data)
                }
            )
        )
    })

    assign(className, addonClass, envir = ns)
}

.registerAddonClasses <- function(ns) {
    .registerOneAddon(ns, "descriptives", NULL)
    .registerOneAddon(ns, "mrfrequencies", "responses")
    .registerOneAddon(ns, "mrcrosstabs", "crosstab")
}

.registerAddonClasses(environment())
rm(.registerAddonClasses, .registerOneAddon)
