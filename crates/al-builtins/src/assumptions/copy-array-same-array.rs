CopyArraySameArray => {
    id: "copy-array-same-array",
    assumed: "CopyArray with one array as destination and source copies each element onto itself: values and codeunit state stay; a JsonObject, a RecordRef, an Interface, and a List or Dictionary held in a Variant stay the same object; a record keeps its field values (unsaved ones too), filter, mark and Blob content; and the length errors are those of two arrays.",
    tests: "No Microsoft test.",
    probe: "corpus PR 2770",
}
