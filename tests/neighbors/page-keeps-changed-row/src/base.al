table 50100 "NB Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Status; Text[30]) { }
    }
    keys { key(PK; "No.") { } }

    trigger OnModify()
    var
        L: Codeunit "NB Log";
    begin
        L.Add('TM' + Format("No.") + '=' + Status);
    end;
}

table 50101 "NB Quiet"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Status; Text[30]) { }
    }
    keys { key(PK; "No.") { } }
}

table 50102 "NB Blob"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Status; Text[30]) { }
        field(3; Note; Blob) { }
    }
    keys { key(PK; "No.") { } }
}

codeunit 50100 "NB Log"
{
    SingleInstance = true;

    var
        Txt: Text;
        Md: Text;

    procedure Add(T: Text)
    begin
        Txt += T + '|';
    end;

    procedure Take(): Text
    begin
        exit(Txt);
    end;

    procedure Start(M: Text)
    begin
        Txt := '';
        Md := M;
    end;

    procedure Mode(): Text
    begin
        exit(Md);
    end;
}

codeunit 50101 "NB Work"
{
    procedure Change(var Rec: Record "NB Row")
    var
        Other: Record "NB Row";
        RR: RecordRef;
        L: Codeunit "NB Log";
    begin
        case L.Mode() of
            'ASSIGN':
                Rec.Status := 'x';
            'MODIFY':
                begin
                    Rec.Status := 'x';
                    Rec.Modify(true);
                end;
            'OTHER':
                begin
                    Other.Get(Rec."No.");
                    Other.Status := 'x';
                    Other.Modify(true);
                end;
            'RECREF':
                begin
                    RR.GetTable(Rec);
                    RR.Field(2).Value := 'x';
                    RR.Modify(true);
                    RR.SetTable(Rec);
                end;
            'DELETE':
                begin
                    Rec.Status := 'x';
                    Rec.Delete();
                end;
            'RENAME':
                Rec.Rename(9);
        end;
    end;

    procedure Note(Name: Text)
    var
        L: Codeunit "NB Log";
    begin
        L.Add(Name);
    end;

    procedure Rows(M: Text)
    var
        R: Record "NB Row";
        L: Codeunit "NB Log";
        I: Integer;
    begin
        R.DeleteAll();
        for I := 1 to 3 do begin
            R."No." := I;
            R.Status := 'n' + Format(I);
            R.Insert();
        end;
        L.Start(M);
    end;

    procedure Stored() Out: Text
    var
        R: Record "NB Row";
        L: Codeunit "NB Log";
    begin
        Out := ' ' + L.Take();
        if R.FindSet() then
            repeat
                Out += ' ' + Format(R."No.") + '=' + R.Status;
            until R.Next() = 0;
    end;
}

codeunit 50102 "NB Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB Subscribed Modify", 'OnModifyRecordEvent', '', false, false)]
    local procedure ModifySeen()
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Subscribed Close", 'OnClosePageEvent', '', false, false)]
    local procedure CloseSeen()
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB Subscribed Read", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ReadSeen()
    begin
    end;
}
