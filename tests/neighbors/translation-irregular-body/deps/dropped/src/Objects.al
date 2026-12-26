// The de-DE, fr-FR and es-ES files have an element inside a `<source>`: BC drops them. The en-US and es-MX files are regular.
// `Lost` has a unit in the dropped files and in the en-US file, `Region` only in the es-MX file, `None` nowhere.
table 52220 "TDF Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; "Lost"; Integer) { Caption = 'Lost field'; }
        field(3; "Region"; Integer) { Caption = 'Region field'; }
        field(4; "None"; Integer) { Caption = 'None field'; }
    }
}

enum 52221 "TDF Enum"
{
    value(0; "Lost") { Caption = 'Lost value'; }
    value(1; "Region") { Caption = 'Region value'; }
    value(2; "None") { Caption = 'None value'; }
}

codeunit 52222 "TDF Texts"
{
    var
        LostLbl: Label 'Lost label';
        RegionLbl: Label 'Region label';
        NoneLbl: Label 'None label';

    procedure Label(Name: Text): Text
    begin
        case Name of
            'Lost':
                exit(LostLbl);
            'Region':
                exit(RegionLbl);
            'None':
                exit(NoneLbl);
        end;
    end;
}
