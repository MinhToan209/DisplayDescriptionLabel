# Presentation hook for the Descriptives addon.
# The native analysis remains the source of all statistics; this hook only
# creates and synchronizes the additional description-labelled table.
applyDescriptionLabels <- function(analysis) {
    target <- if (!is.null(analysis$parent)) analysis$parent else analysis
    if (is.null(target$results))
        return(invisible(list()))

    displayLabel(
        results = target$results,
        data = target$data,
        options = target$options
    )
}
