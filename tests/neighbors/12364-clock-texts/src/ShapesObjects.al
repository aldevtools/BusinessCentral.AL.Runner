page 50010 "NB Clock Document"
{
    PageType = Document;
    SourceTable = "CTX Clock Route";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(DT; Rec.DT) { ApplicationArea = All; }
        }
    }
}

page 50011 "NB Clock List Vars"
{
    PageType = List;
    SourceTable = "CTX Clock Route";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(GT; GT)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Text := '12:34';
                        exit(true);
                    end;
                }
            }
        }
    }

    var
        GT: Time;
}

report 50012 "NB Clock Request Table"
{
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "CTX Clock Route";

        layout
        {
            area(Content)
            {
                field(T; Rec.T)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Text := '';
                        exit(true);
                    end;
                }
            }
        }
    }
}
