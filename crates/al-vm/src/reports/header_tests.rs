/// corpus:"LT Hdr Lines"/Lines_Window1 and corpus:"LT PnB SaveAs Xml"/Header_Lines: the
/// header's ExtensionName is the app's name, " by " and its publisher.
#[test]
fn the_extension_name_of_the_header_names_the_publisher() {
    assert_eq!(
        super::dataset_header::header_extension_name("AL Language Coverage Tests", "AL Language"),
        "AL Language Coverage Tests by AL Language"
    );
}
