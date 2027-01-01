// A subform with both row triggers that needs more than one load of lines, after a move of the host (Host_*) and after an
// action that changes the link (Link_*). D = rows from the landed line downward, that line included; A = rows above it.
// Expected traces: the cells H_* and X_* of corpus PR 3222. r/c = OnAfterGetRecord/OnAfterGetCurrRecord and the line, =n the
// line shown after it; r201..161 = the lines 201, 199 and so on to 161.
codeunit 80850 "NB SL Long Log"
{
    SingleInstance = true;

    var
        Done: TextBuilder;
        Kind: Text[1];
        FirstNo: Integer;
        LastNo: Integer;

    procedure Add(NewKind: Text[1]; No: Integer)
    begin
        if Continues(NewKind, No) then begin
            LastNo := No;
            exit;
        end;
        Flush();
        Kind := NewKind;
        FirstNo := No;
        LastNo := No;
    end;

    local procedure Continues(NewKind: Text[1]; No: Integer): Boolean
    begin
        if (NewKind <> Kind) or (NewKind <> 'r') then
            exit(false);
        if FirstNo = LastNo then
            exit(Abs(No - LastNo) = 2);
        if FirstNo < LastNo then
            exit(No - LastNo = 2);
        exit(No - LastNo = -2);
    end;

    local procedure Flush()
    begin
        if Kind = '' then
            exit;
        Done.Append(Kind + Format(FirstNo, 0, 9));
        if LastNo <> FirstNo then
            Done.Append('..' + Format(LastNo, 0, 9));
        Done.Append(' ');
        Kind := '';
    end;

    procedure Take() Result: Text
    begin
        Flush();
        Result := Done.ToText();
        Clear(Done);
    end;
}

table 80850 "NB SL Long Doc"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; "Link Code"; Code[10]) { }
    }
    keys { key(PK; "No.") { } }
}

table 80851 "NB SL Long Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Doc No."; Code[10]) { }
    }
    keys { key(PK; "Line No.") { } }
}

page 80850 "NB SL Long Lines"
{
    PageType = ListPart;
    SourceTable = "NB SL Long Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('r', Rec."Line No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('c', Rec."Line No.");
    end;

    var
        Log: Codeunit "NB SL Long Log";
}

page 80851 "NB SL Long Card"
{
    PageType = Card;
    SourceTable = "NB SL Long Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SL Long Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("Link Code");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ChangeLink)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec."Link Code" := 'D2';
                    Rec.Modify();
                end;
            }
            action(ChangeLinkBack)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec."Link Code" := 'D1';
                    Rec.Modify();
                end;
            }
            action(KeepLink)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

codeunit 80851 "NB SL Long Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SL Long Log";

    [Test] procedure Host_D1_A20() begin HostMove(1, 20, 'r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Host_D1_A21() begin HostMove(1, 21, 'r201..161 r201 r161..159 r201 r201 c201 =201'); end;
    [Test] procedure Host_D1_A40() begin HostMove(1, 40, 'r201..161 r201 r161..121 r201 r201 c201 =201'); end;
    [Test] procedure Host_D1_A41() begin HostMove(1, 41, 'r201..161 r201 r161..121 r201 r201 c201 =201'); end;
    [Test] procedure Host_D4_A21() begin HostMove(4, 21, 'r201..207 r201..161 r201 r161..159 r201 r201 c201 =201'); end;
    [Test] procedure Host_D5_A20() begin HostMove(5, 20, 'r201..209 r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Host_D5_A21() begin HostMove(5, 21, 'r201..209 r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Host_D5_A40() begin HostMove(5, 40, 'r201..209 r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Host_D9_A21() begin HostMove(9, 21, 'r201..217 r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Host_D10_A21() begin HostMove(10, 21, 'r201..219 r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Host_D10_A41() begin HostMove(10, 41, 'r201..219 r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Host_D11_A21() begin HostMove(11, 21, 'r201..221 r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Host_D19_A21() begin HostMove(19, 21, 'r201..237 r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Host_D19_A41() begin HostMove(19, 41, 'r201..237 r201..161 r201 r201 c201 =201'); end;

    [Test] procedure Link_D1_A0() begin LinkChange(1, 0, 'r201 r201 c201 =201'); end;
    [Test] procedure Link_D1_A1() begin LinkChange(1, 1, 'r201..199 r201 r201 c201 =201'); end;
    [Test] procedure Link_D2_A1() begin LinkChange(2, 1, 'r201..203 r201..199 r201 r201 c201 =201'); end;
    [Test] procedure Link_D11_A9() begin LinkChange(11, 9, 'r201..221 r201..183 r201 r201 c201 =201'); end;
    [Test] procedure Link_D11_A10() begin LinkChange(11, 10, 'r201..221 r201..181 r201 r201 c201 =201'); end;
    [Test] procedure Link_D21_A20() begin LinkChange(21, 20, 'r201..239 r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Link_D1_A20() begin LinkChange(1, 20, 'r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Link_D1_A21() begin LinkChange(1, 21, 'r201..161 r201 r161..159 r201 r201 c201 =201'); end;
    [Test] procedure Link_D1_A41() begin LinkChange(1, 41, 'r201..161 r201 r161..121 r201 r121..119 r201 r201 c201 =201'); end;
    [Test] procedure Link_D5_A20() begin LinkChange(5, 20, 'r201..209 r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Link_D5_A21() begin LinkChange(5, 21, 'r201..209 r201..161 r201 r161..159 r201 r201 c201 =201'); end;
    [Test] procedure Link_D5_A40() begin LinkChange(5, 40, 'r201..209 r201..161 r201 r161..121 r201 r201 c201 =201'); end;
    [Test] procedure Link_D5_A41() begin LinkChange(5, 41, 'r201..209 r201..161 r201 r161..119 r201 r201 c201 =201'); end;
    [Test] procedure Link_D10_A41() begin LinkChange(10, 41, 'r201..219 r201..161 r201 r161..119 r201 r201 c201 =201'); end;
    [Test] procedure Link_D10_A50() begin LinkChange(10, 50, 'r201..219 r201..161 r201 r201 c201 =201'); end;
    [Test] procedure Link_D11_A41() begin LinkChange(11, 41, 'r201..221 r201..161 r201 r161..119 r201 r201 c201 =201'); end;
    [Test] procedure Link_D19_A41() begin LinkChange(19, 41, 'r201..237 r201..161 r201 r201 c201 =201'); end;

    local procedure HostMove(Down: Integer; Above: Integer; Want: Text)
    var
        Host: TestPage "NB SL Long Card";
    begin
        OpenOnLine200(Host, Down, Above);
        Host.GoToKey('D2');
        Check(Host, Want);
    end;

    local procedure LinkChange(Down: Integer; Above: Integer; Want: Text)
    var
        Host: TestPage "NB SL Long Card";
    begin
        OpenOnLine200(Host, Down, Above);
        Host.ChangeLink.Invoke();
        Check(Host, Want);
    end;

    // D1 holds the even numbers around 200, D2 the odd numbers around 201, as many above and below.
    local procedure OpenOnLine200(var Host: TestPage "NB SL Long Card"; Down: Integer; Above: Integer)
    var
        Doc: Record "NB SL Long Doc";
        Line: Record "NB SL Long Line";
        DocIndex: Integer;
        i: Integer;
    begin
        Doc.DeleteAll();
        Line.DeleteAll();
        for DocIndex := 1 to 2 do begin
            Doc."No." := 'D' + Format(DocIndex);
            Doc."Link Code" := Doc."No.";
            Doc.Insert();
            for i := -Above to Down - 1 do begin
                Line."Line No." := 199 + DocIndex + 2 * i;
                Line."Doc No." := Doc."No.";
                Line.Insert();
            end;
        end;
        Commit();
        Host.OpenEdit();
        Host.Lines.GoToKey(200);
        Log.Take();
    end;

    local procedure Check(var Host: TestPage "NB SL Long Card"; Want: Text)
    var
        Got: Text;
    begin
        Got := Log.Take() + '=' + Host.Lines."Line No.".Value();
        if Got <> Want then
            Error('want %1, got %2', Want, Got);
    end;
}
