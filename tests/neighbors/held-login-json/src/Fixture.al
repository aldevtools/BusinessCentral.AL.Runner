// Neighbors of the held login image that holds a JSON value (al-vm held_login.rs `held_image`, login_image/json.rs
// `json_as_measured`) and a TestPage variable that was never opened (al-vm pages/state `never_opened`). The login (raised
// by System Application's login code) fills three SingleInstance codeunits; later codeunits start from that login.
table 52900 "NJ Login Row" { DataClassification = SystemMetadata; fields { field(1; "Entry No."; Integer) { AutoIncrement = true; } } keys { key(PK; "Entry No.") { Clustered = true; } } }

page 52901 "NJ Card"
{
    PageType = Card;
    SourceTable = "NJ Login Row";

    layout
    {
        area(Content)
        {
            field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
        }
    }
}

codeunit 52902 "NJ Assert"
{
    procedure Equal(Expected: Text; Actual: Text; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}

// The measured holder: a JsonObject with an Integer child, as the login of corpus:"ML T Hub Disabled" leaves it.
codeunit 52903 "NJ Object Holder"
{
    SingleInstance = true;

    var
        Obj: JsonObject;

    procedure Fill()
    begin
        Obj.Add('k', 1);
    end;

    procedure Has(): Boolean
    begin
        exit(Obj.Contains('k'));
    end;
}

// A SingleInstance codeunit of another kind: a never-opened TestPage and an Integer.
codeunit 52904 "NJ Page Holder"
{
    SingleInstance = true;

    var
        Held: TestPage "NJ Card";
        IntV: Integer;

    procedure Fill()
    begin
        IntV := 7;
    end;

    procedure Int(): Integer
    begin
        exit(IntV);
    end;

    procedure OpenAndClose()
    begin
        Held.OpenView();
        Held.Close();
    end;
}

codeunit 52905 "NJ Login Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        Row: Record "NJ Login Row";
        Objs: Codeunit "NJ Object Holder";
        Pages: Codeunit "NJ Page Holder";
    begin
        if CurrentClientType() <> ClientType::Web then
            exit;
        Row.Init();
        Row.Insert();
        Objs.Fill();
        Pages.Fill();
    end;
}
