// The three cells of corpus PR 2632 (LastOnLongListStepsOverLoads.al, BC 28.5) whose read log after a page action still differs
// on the head (issue 11786).

table 63570 "NB LL OL Bin"
{
    fields { field(1; "Code"; Code[20]) { } field(2; Room; Integer) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}
table 63571 "NB LL OL Grp"
{
    fields { field(1; Grp; Integer) { } field(2; No; Integer) { } }
    keys { key(PK; Grp, No) { Clustered = true; } }
}
codeunit 63518 "NB LL OL Log"
{
    SingleInstance = true;
    var
        T: Text;
    procedure Add(S: Text) begin T += S + ' '; end;
    procedure Take() R: Text begin R := T; T := ''; end;
}

page 63572 "NB LL OL Bins"
{
    PageType = List; ApplicationArea = All;
    SourceTable = "NB LL OL Bin";
    Editable = false;
    layout { area(Content) { repeater(Rows) {
        field("Code"; Rec."Code") { }
        field(RoomShown; RoomShown) { }
    } } }
    actions { area(Processing) { action(ShowAll) {
        trigger OnAction() begin Rec.SetRange(Room); CurrPage.Update(false); end;
    } } }
    trigger OnOpenPage() begin Rec.SetFilter(Room, '>0'); end;
    trigger OnAfterGetRecord() begin RoomShown := Format(Rec.Room); Log.Add(DelChr(Rec."Code", '=', 'A')); end;
    var Log: Codeunit "NB LL OL Log"; RoomShown: Text;
}
page 63573 "NB LL OL Rec"
{
    PageType = List; ApplicationArea = All;
    SourceTable = "NB LL OL Grp";
    Editable = false;
    layout { area(Content) { repeater(Rows) {
        field(Grp; Rec.Grp) { }
        field(No; Rec.No) { }
    } } }
    actions { area(Processing) { action(NextGroup) {
        trigger OnAction() begin Rec.SetRange(Grp, 2); if Rec.FindFirst() then; CurrPage.Update(false); end;
    } } }
    trigger OnOpenPage() begin Rec.SetRange(Grp, 1); end;
    trigger OnAfterGetRecord() begin Log.Add(Format(Rec.No)); end;
    var Log: Codeunit "NB LL OL Log";
}
page 63574 "NB LL OL Curr"
{
    PageType = List; ApplicationArea = All;
    SourceTable = "NB LL OL Grp";
    Editable = false;
    layout { area(Content) { repeater(Rows) {
        field(Grp; Rec.Grp) { }
        field(No; Rec.No) { }
    } } }
    actions { area(Processing) { action(NextGroup) {
        trigger OnAction() begin Rec.SetRange(Grp, 2); if Rec.FindFirst() then; CurrPage.Update(false); end;
    } } }
    trigger OnOpenPage() begin Rec.SetRange(Grp, 1); end;
    trigger OnAfterGetRecord() begin Log.Add(Format(Rec.No)); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('C' + Format(Rec.No)); end;
    var Log: Codeunit "NB LL OL Log";
}

codeunit 63517 "NB LL Over Loads"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB LL OL Log";

    local procedure SeedGrp()
    var R: Record "NB LL OL Grp"; G: Integer; I: Integer;
    begin
        R.DeleteAll();
        for G := 1 to 2 do for I := 1 to 60 do begin R.Grp := G; R.No := I; R.Insert(); end;
        Log.Take();
    end;

    [Test] procedure Bins25_Count_T()
    var P: TestPage "NB LL OL Bins"; B: Record "NB LL OL Bin"; S: Text; I: Integer; More: Boolean;
    begin
        B.DeleteAll();
        for I := 1 to 25 do begin
            B."Code" := 'A' + Format(I, 2, '<Integer,2><Filler Character,0>');
            B.Room := 0; if I in [1, 3] then B.Room := 6;
            B.Insert();
        end;
        Log.Take();
        P.OpenView(); S := 'open[' + Log.Take() + ']';
        P.Next(); S += ' n=' + P."Code".Value + '[' + Log.Take() + ']';
        P.First(); S += ' f=' + P."Code".Value + '[' + Log.Take() + ']';
        P.ShowAll.Invoke(); S += ' act=' + P."Code".Value + '[' + Log.Take() + ']';
        P.Next(); S += ' n=' + P."Code".Value + '[' + Log.Take() + ']';
        P.First(); S += ' f=' + P."Code".Value + '[' + Log.Take() + ']';
        repeat
            More := P.Next();
            S += ' ' + Format(More) + '=' + P."Code".Value + '[' + Log.Take() + ']';
        until not More;
        Check(S, 'open[01;03;01;] n=A03[] f=A01[] act=A01[01;01;' + Rows(1, 20) + '01;] n=A02[] f=A01[] Yes=A02[] Yes=A03[] Yes=A04[] Yes=A05[] Yes=A06[] Yes=A07[] Yes=A08[] Yes=A09[] Yes=A10[] Yes=A11[] Yes=A12[] Yes=A13[] Yes=A14[] Yes=A15[] Yes=A16[] Yes=A17[] Yes=A18[] Yes=A19[] Yes=A20[' + Rows(19, 25) + '] Yes=A21[] Yes=A22[] Yes=A23[] Yes=A24[] Yes=A25[] No=A25[]');
    end;

    [Test] procedure GrpRec_T()
    var P: TestPage "NB LL OL Rec"; S: Text;
    begin
        SeedGrp(); P.OpenView(); S := 'open[' + Log.Take() + ']';
        S += ' g=' + Format(P.GoToKey(1, 50)) + P.No.Value + '[' + Log.Take() + ']';
        P.NextGroup.Invoke(); S += ' act=' + P.No.Value + '[' + Log.Take() + ']';
        S += ' g=' + Format(P.GoToKey(2, 50)) + P.No.Value + '[' + Log.Take() + ']';
        S += ' n=' + Format(P.Next()) + P.No.Value + '[' + Log.Take() + ']';
        S += ' p=' + Format(P.Previous()) + P.No.Value + '[' + Log.Take() + ']';
        S += ' g=' + Format(P.GoToKey(1, 50)) + P.No.Value + '[' + Log.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;] g=Yes50[' + Rows(19, 40) + Rows(39, 60) + '] act=1[50;50;1;60;1;' + Rows(1, 20) + '1;] g=Yes50[' + Rows(19, 40) + Rows(39, 60) + '] n=Yes51[] p=Yes50[] g=No50[59;60;]');
    end;

    [Test] procedure GrpCurr_T()
    var P: TestPage "NB LL OL Curr"; S: Text;
    begin
        SeedGrp(); P.OpenView(); S := 'open[' + Log.Take() + ']';
        S += ' g=' + Format(P.GoToKey(1, 50)) + P.No.Value + '[' + Log.Take() + ']';
        P.NextGroup.Invoke(); S += ' act=' + P.No.Value + '[' + Log.Take() + ']';
        S += ' g=' + Format(P.GoToKey(2, 50)) + P.No.Value + '[' + Log.Take() + ']';
        S += ' n=' + Format(P.Next()) + P.No.Value + '[' + Log.Take() + ']';
        S += ' p=' + Format(P.Previous()) + P.No.Value + '[' + Log.Take() + ']';
        Check(S, 'open[' + Rows(1, 20) + '1;1;C1;] g=Yes50[2;2;C2;3;3;C3;4;4;C4;5;5;C5;6;6;C6;7;7;C7;8;8;C8;9;9;C9;10;10;C10;11;11;C11;12;12;C12;13;13;C13;14;14;C14;15;15;C15;16;16;C16;17;17;C17;18;18;C18;19;19;C19;' + Rows(20, 40) + '20;20;C20;21;21;C21;22;22;C22;23;23;C23;24;24;C24;25;25;C25;26;26;C26;27;27;C27;28;28;C28;29;29;C29;30;30;C30;31;31;C31;32;32;C32;33;33;C33;34;34;C34;35;35;C35;36;36;C36;37;37;C37;38;38;C38;39;39;C39;' + Rows(40, 60) + '40;40;C40;41;41;C41;42;42;C42;43;43;C43;44;44;C44;45;45;C45;46;46;C46;47;47;C47;48;48;C48;49;49;C49;50;50;C50;] act=1[50;1;60;60;C60;1;' + Rows(1, 20) + '1;1;C1;] g=Yes50[2;2;C2;3;3;C3;4;4;C4;5;5;C5;6;6;C6;7;7;C7;8;8;C8;9;9;C9;10;10;C10;11;11;C11;12;12;C12;13;13;C13;14;14;C14;15;15;C15;16;16;C16;17;17;C17;18;18;C18;19;19;C19;' + Rows(20, 40) + '20;20;C20;21;21;C21;22;22;C22;23;23;C23;24;24;C24;25;25;C25;26;26;C26;27;27;C27;28;28;C28;29;29;C29;30;30;C30;31;31;C31;32;32;C32;33;33;C33;34;34;C34;35;35;C35;36;36;C36;37;37;C37;38;38;C38;39;39;C39;' + Rows(40, 60) + '40;40;C40;41;41;C41;42;42;C42;43;43;C43;44;44;C44;45;45;C45;46;46;C46;47;47;C47;48;48;C48;49;49;C49;50;50;C50;] n=Yes51[51;51;C51;] p=Yes50[50;50;C50;]');
    end;

    local procedure Rows(First: Integer; Last: Integer) Result: Text
    var
        i: Integer;
    begin
        for i := First to Last do
            Result += Format(i) + ';';
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('actual %1, expected %2', Actual, Expected);
    end;
}
