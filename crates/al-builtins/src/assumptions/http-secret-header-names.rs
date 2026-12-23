HttpSecretHeaderNames => {
    id: "http-secret-header-names",
    assumed: "HttpHeaders keeps plain and SecretText values in one list (corpus PR PRNUM, measured with a standalone extension on the 28 series, minor 5): Keys lists every name once, in first-add order, with the casing of the first add; a name with any SecretText value is secret as a whole (Contains false, GetValues false, ContainsSecret true, GetSecretValues returns all its values in add order); Add and TryAddWithoutValidation check and store a SecretText like the same text.",
    tests: "A test that adds a header from a SecretText (Authorization, API keys) and reads Keys, or mixes text and SecretText under one name.",
    probe: "Corpus PR PRNUM. The order of the values of a mixed name is measured only with SecretText.Unwrap, which a Cloud app does not have. WriteFrom over a secret Content-Type is not measured.",
}
