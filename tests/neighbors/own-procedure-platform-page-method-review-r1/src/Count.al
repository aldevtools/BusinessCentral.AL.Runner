// Five procedures of the name (corpus PR 3022, codeunit "OPM3 Own Method Count Tests"): BC runs the platform method, as
// beside one or two. In page code one overload takes no parameter; in extension code every overload takes parameters,
// where `CurrPage.Update()` is not run (as on main).
page 65340 "OPM3 P5"
{
    PageType = Card;
    SourceTable = "OPM2 Row";

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        3: CurrPage.Update();
                        5: CurrPage.Update(false);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SaveRecord() begin Log.Add('own'); end;
    local procedure SaveRecord(I: Integer) begin Log.Add('own2'); end;
    local procedure SaveRecord(T: Text) begin Log.Add('own3'); end;
    local procedure SaveRecord(I: Integer; J: Integer) begin Log.Add('own4'); end;
    local procedure SaveRecord(T: Text; U: Text) begin Log.Add('own5'); end;
    local procedure Update() begin Log.Add('own'); end;
    local procedure Update(I: Integer) begin Log.Add('own2'); end;
    local procedure Update(T: Text) begin Log.Add('own3'); end;
    local procedure Update(I: Integer; J: Integer) begin Log.Add('own4'); end;
    local procedure Update(T: Text; U: Text) begin Log.Add('own5'); end;
}

page 65341 "OPM3 XN5" { PageType = Card; SourceTable = "OPM2 Row"; }

pageextension 65340 "OPM3 XN5 Ext" extends "OPM3 XN5"
{
    actions
    {
        addlast(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        3: CurrPage.Update();
                        5: CurrPage.Update(false);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SaveRecord(I: Integer) begin Log.Add('own2'); end;
    local procedure SaveRecord(T: Text) begin Log.Add('own3'); end;
    local procedure SaveRecord(I: Integer; J: Integer) begin Log.Add('own4'); end;
    local procedure SaveRecord(T: Text; U: Text) begin Log.Add('own5'); end;
    local procedure SaveRecord(I: Integer; T: Text) begin Log.Add('own6'); end;
    local procedure Update(I: Integer) begin Log.Add('own2'); end;
    local procedure Update(T: Text) begin Log.Add('own3'); end;
    local procedure Update(I: Integer; J: Integer) begin Log.Add('own4'); end;
    local procedure Update(T: Text; U: Text) begin Log.Add('own5'); end;
    local procedure Update(I: Integer; T: Text) begin Log.Add('own6'); end;
}

codeunit 65341 "OPM3 Own Method Count Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "OPM2 Log";

    local procedure RunOne(Page_: Integer)
    var
        P5: TestPage "OPM3 P5";
        XN5: TestPage "OPM3 XN5";
    begin
        case Page_ of
            1: begin P5.OpenView(); P5.Go.Invoke(); end;
            2: begin XN5.OpenView(); XN5.Go.Invoke(); end;
        end;
    end;

    local procedure Check(Page_: Integer)
    var
        N: Integer;
        L: Text;
        E: Text;
        Got: Text;
    begin
        for N := 1 to 5 do
            if N in [1, 3, 5] then begin
                Log.Take();
                Log.SetWhich(N);
                ClearLastError();
                asserterror
                begin
                    RunOne(Page_);
                    Error('ran');
                end;
                L := Log.Take();
                E := GetLastErrorText();
                if E = 'ran' then
                    E := '';
                Got += StrSubstNo('%1=%2[%3] ', N, L, CopyStr(E, 1, 45));
            end;
        if Got <> '1=[] 3=[] 5=[] ' then
            Error('%1', Got);
    end;

    [Test]
    procedure PageFive() begin Check(1); end;
    [Test]
    procedure ExtensionFiveNoParameterless() begin Check(2); end;
}
