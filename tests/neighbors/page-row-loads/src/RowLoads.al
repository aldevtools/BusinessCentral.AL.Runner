codeunit 94880 "W Trace"
{
    SingleInstance = true;

    var
        Kinds: List of [Text];
        Nums: List of [Integer];
        Ids: Integer;
        LastPat: array[2] of Text;
        PatFrom: array[2] of Integer;
        PatTo: array[2] of Integer;
        Acc: array[2] of Text;

    procedure Reset()
    begin
        Clear(Kinds);
        Clear(Nums);
        Ids := 0;
        RleReset();
    end;

    procedure NewId(): Integer
    begin
        Ids += 1;
        exit(Ids);
    end;

    procedure Add(Kind: Text; Num: Integer)
    begin
        Kinds.Add(Kind);
        Nums.Add(Num);
    end;

    local procedure Follows(J: Integer; Kind: Text; Dir: Integer): Boolean
    begin
        if J >= Kinds.Count() then
            exit(false);
        if Kinds.Get(J + 1) <> Kind then
            exit(false);
        exit(Nums.Get(J + 1) - Nums.Get(J) = Dir);
    end;

    local procedure Show(Num: Integer; Base: Integer): Text
    begin
        if Base = 0 then
            exit(Format(Num));
        if Num >= Base then
            exit('+' + Format(Num - Base));
        exit('-' + Format(Base - Num));
    end;

    procedure Take(Base: Integer) Result: Text
    var
        I: Integer;
        J: Integer;
        Dir: Integer;
    begin
        I := 1;
        while I <= Kinds.Count() do begin
            J := I;
            Dir := 0;
            if Follows(I, Kinds.Get(I), 1) then
                Dir := 1
            else
                if Follows(I, Kinds.Get(I), -1) then
                    Dir := -1;
            if Dir <> 0 then
                while Follows(J, Kinds.Get(I), Dir) do
                    J += 1;
            if Result <> '' then
                Result += ';';
            Result += Kinds.Get(I) + Show(Nums.Get(I), Base);
            if J > I then
                Result += '..' + Show(Nums.Get(J), Base);
            I := J + 1;
        end;
        Clear(Kinds);
        Clear(Nums);
    end;

    procedure RleReset()
    begin
        Clear(LastPat);
        Clear(PatFrom);
        Clear(PatTo);
        Clear(Acc);
    end;

    procedure Rle(Ch: Integer; Pos: Integer; Pat: Text)
    begin
        if (PatFrom[Ch] <> 0) and (Pat = LastPat[Ch]) then begin
            PatTo[Ch] := Pos;
            exit;
        end;
        Flush(Ch);
        LastPat[Ch] := Pat;
        PatFrom[Ch] := Pos;
        PatTo[Ch] := Pos;
    end;

    local procedure Flush(Ch: Integer)
    begin
        if PatFrom[Ch] = 0 then
            exit;
        if PatFrom[Ch] = PatTo[Ch] then
            Acc[Ch] += '[' + Format(PatFrom[Ch]) + ']' + LastPat[Ch] + ' '
        else
            Acc[Ch] += '[' + Format(PatFrom[Ch]) + '..' + Format(PatTo[Ch]) + ']' + LastPat[Ch] + ' ';
        PatFrom[Ch] := 0;
    end;

    procedure RleTake(Ch: Integer) Result: Text
    begin
        Flush(Ch);
        Result := Acc[Ch];
        Acc[Ch] := '';
    end;
}

codeunit 94882 "W Check"
{
    SingleInstance = true;

    var
        Got: Text;

    procedure Reset()
    begin
        Got := '';
    end;

    procedure Observe(Name: Text; Value: Text)
    begin
        Got += Name + '=' + Value + '~';
    end;

    procedure Finish(Expected: Text)
    begin
        if Got <> Expected then
            Error('Expected <%1>, got <%2>', Expected, Got);
    end;
}

table 94801 "W Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Head No."; Code[20]) { }
        field(2; "No."; Integer) { }
        field(3; Val; Code[10]) { }
    }
    keys { key(PK; "Head No.", "No.") { Clustered = true; } }
}

page 94802 "W List T"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "W Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Val; Rec.Val) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "W Trace";
    begin
        Log.Add('r', Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "W Trace";
    begin
        Log.Add('c', Rec."No.");
    end;
}

page 94803 "W List N"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "W Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Val; Rec.Val) { }
            }
        }
    }
}

page 94804 "W Part T"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "W Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Val; Rec.Val) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "W Trace";
    begin
        Log.Add('r', Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "W Trace";
    begin
        Log.Add('c', Rec."No.");
    end;
}

page 94805 "W Part N"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "W Line";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { }
                field(Val; Rec.Val) { }
            }
        }
    }
}

codeunit 94860 "W LT"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "W Check";
        Log: Codeunit "W Trace";

    local procedure Initialize(N: Integer)
    var
        Line: Record "W Line";
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to N do begin
            Line."Head No." := 'H2';
            Line."No." := I;
            Line.Val := 'OLD';
            Line.Insert();
        end;
        Commit();
        Log.Reset();
        Observer.Reset();
    end;

    local procedure DbModAll()
    var
        Line: Record "W Line";
    begin
        Line.ModifyAll(Val, 'NEW');
        Commit();
    end;

    local procedure Open(var Pg: TestPage "W List T"; N: Integer)
    begin
        Initialize(N);
        Pg.OpenEdit();
        Observer.Observe('open', Log.Take(0));
        Rd(Pg, 'rd');
    end;

    local procedure Rd(var Pg: TestPage "W List T"; Name: Text)
    begin
        Observer.Observe(Name, Pg.Val.Value() + '@' + Pg."No.".Value() + ' | ' + Log.Take(0));
    end;

    local procedure Walk(var Pg: TestPage "W List T"; Name: Text; Forward: Boolean)
    var
        Line: Record "W Line";
        Pos: Integer;
        Steps: Integer;
        Moved: Boolean;
    begin
        Line.FindLast();
        Log.RleReset();
        Evaluate(Pos, Pg."No.".Value());
        Moved := true;
        while Moved and not (Forward and (Pos = Line."No.")) do begin
            if Forward then
                Moved := Pg.Next()
            else
                Moved := Pg.Previous();
            if Moved then begin
                Evaluate(Pos, Pg."No.".Value());
                Log.Rle(1, Pos, Log.Take(Pos));
                Log.Rle(2, Pos, Pg.Val.Value());
                Steps += 1;
            end;
        end;
        Observer.Observe(Name + ' log', Log.RleTake(1));
        Observer.Observe(Name + ' val', Log.RleTake(2));
        Observer.Observe(Name + ' end', Format(Steps) + ' | ' + Log.Take(0));
    end;

    local procedure OW(N: Integer; Expected: Text)
    var
        Pg: TestPage "W List T";
    begin
        Open(Pg, N);
        Walk(Pg, 'w', true);
        Walk(Pg, 'b', false);
        Observer.Finish(Expected);
    end;

    local procedure LA(N: Integer; Expected: Text)
    var
        Pg: TestPage "W List T";
    begin
        Open(Pg, N);
        Pg.Last();
        Rd(Pg, 'stand');
        Walk(Pg, 'b', false);
        Walk(Pg, 'w', true);
        Observer.Finish(Expected);
    end;

    local procedure ST(N: Integer; AtLast: Boolean; Expected: Text)
    var
        Pg: TestPage "W List T";
    begin
        Open(Pg, N);
        if AtLast then
            Pg.Last();
        Rd(Pg, 'stand');
        DbModAll();
        Walk(Pg, 'b', false);
        Walk(Pg, 'w', true);
        Walk(Pg, 'b2', false);
        Observer.Finish(Expected);
    end;

    [Test]
    procedure LT_OW_1()
    begin
        OW(1, 'open=r1;r1;c1~rd=OLD@1 | ~w log=~w val=~w end=0 | ~b log=~b val=~b end=0 | ~');
    end;

    [Test]
    procedure LT_LA_1()
    begin
        LA(1, 'open=r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | c0;r1;r1;c1~b log=~b val=~b end=0 | ~w log=~w val=~w end=0 | ~');
    end;

    [Test]
    procedure LT_OW_19()
    begin
        OW(19, 'open=r1..19;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 ~w val=[2..19]OLD ~w end=18 | ~b log=[18..1]r+0;r+0;c+0 ~b val=[18..1]OLD ~b end=18 | ~');
    end;

    [Test]
    procedure LT_LA_19()
    begin
        LA(19, 'open=r1..19;r1;r1;c1~rd=OLD@1 | ~stand=OLD@19 | c0;r19;r19;c19~b log=[18..1]r+0;r+0;c+0 ~b val=[18..1]OLD ~b end=18 | ~w log=[2..19]r+0;r+0;c+0 ~w val=[2..19]OLD ~w end=18 | ~');
    end;

    [Test]
    procedure LT_ST_f_19()
    begin
        ST(19, false, 'open=r1..19;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 ~w val=[2..19]NEW ~w end=18 | ~b2 log=[18..1]r+0;r+0;c+0 ~b2 val=[18..1]NEW ~b2 end=18 | ~');
    end;

    [Test]
    procedure LT_ST_last_19()
    begin
        ST(19, true, 'open=r1..19;r1;r1;c1~rd=OLD@1 | ~stand=OLD@19 | c0;r19;r19;c19~b log=[18..1]r+0;r+0;c+0 ~b val=[18..1]NEW ~b end=18 | ~w log=[2..19]r+0;r+0;c+0 ~w val=[2..19]NEW ~w end=18 | ~b2 log=[18..1]r+0;r+0;c+0 ~b2 val=[18..1]NEW ~b2 end=18 | ~');
    end;

    [Test]
    procedure LT_OW_20()
    begin
        OW(20, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..20]r+0;r+0;c+0 ~w val=[2..20]OLD ~w end=19 | ~b log=[19..1]r+0;r+0;c+0 ~b val=[19..1]OLD ~b end=19 | ~');
    end;

    [Test]
    procedure LT_LA_20()
    begin
        LA(20, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@20 | c0;r20;r20;c20~b log=[19..1]r+0;r+0;c+0 ~b val=[19..1]OLD ~b end=19 | ~w log=[2..20]r+0;r+0;c+0 ~w val=[2..20]OLD ~w end=19 | ~');
    end;

    [Test]
    procedure LT_ST_f_20()
    begin
        ST(20, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..20]r+0;r+0;c+0 ~w val=[2..20]NEW ~w end=19 | ~b2 log=[19..1]r+0;r+0;c+0 ~b2 val=[19..1]NEW ~b2 end=19 | ~');
    end;

    [Test]
    procedure LT_ST_last_20()
    begin
        ST(20, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@20 | c0;r20;r20;c20~b log=[19..1]r+0;r+0;c+0 ~b val=[19..1]NEW ~b end=19 | ~w log=[2..20]r+0;r+0;c+0 ~w val=[2..20]NEW ~w end=19 | ~b2 log=[19..1]r+0;r+0;c+0 ~b2 val=[19..1]NEW ~b2 end=19 | ~');
    end;

    [Test]
    procedure LT_OW_21()
    begin
        OW(21, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+1;r+0;r+0;c+0 [21]r+0;r+0;c+0 ~w val=[2..21]OLD ~w end=20 | ~b log=[20..1]r+0;r+0;c+0 ~b val=[20..1]OLD ~b end=20 | ~');
    end;

    [Test]
    procedure LT_LA_21()
    begin
        LA(21, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@21 | r20..21;c0;r21;r21;c21~b log=[20..1]r+0;r+0;c+0 ~b val=[20..1]OLD ~b end=20 | ~w log=[2..21]r+0;r+0;c+0 ~w val=[2..21]OLD ~w end=20 | ~');
    end;

    [Test]
    procedure LT_ST_f_21()
    begin
        ST(21, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+1;r+0;r+0;c+0 [21]r+0;r+0;c+0 ~w val=[2..21]NEW ~w end=20 | ~b2 log=[20..1]r+0;r+0;c+0 ~b2 val=[20..1]NEW ~b2 end=20 | ~');
    end;

    [Test]
    procedure LT_ST_last_21()
    begin
        ST(21, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@21 | r20..21;c0;r21;r21;c21~b log=[20..1]r+0;r+0;c+0 ~b val=[20..1]NEW ~b end=20 | ~w log=[2..21]r+0;r+0;c+0 ~w val=[2..21]NEW ~w end=20 | ~b2 log=[20..1]r+0;r+0;c+0 ~b2 val=[20..1]NEW ~b2 end=20 | ~');
    end;

    [Test]
    procedure LT_OW_39()
    begin
        OW(39, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+19;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 ~w val=[2..39]OLD ~w end=38 | ~b log=[38..1]r+0;r+0;c+0 ~b val=[38..1]OLD ~b end=38 | ~');
    end;

    [Test]
    procedure LT_LA_39()
    begin
        LA(39, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@39 | r20..39;c0;r39;r39;c39~b log=[38..1]r+0;r+0;c+0 ~b val=[38..1]OLD ~b end=38 | ~w log=[2..39]r+0;r+0;c+0 ~w val=[2..39]OLD ~w end=38 | ~');
    end;

    [Test]
    procedure LT_ST_f_39()
    begin
        ST(39, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+19;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 ~w val=[2..39]NEW ~w end=38 | ~b2 log=[38..1]r+0;r+0;c+0 ~b2 val=[38..1]NEW ~b2 end=38 | ~');
    end;

    [Test]
    procedure LT_ST_last_39()
    begin
        ST(39, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@39 | r20..39;c0;r39;r39;c39~b log=[38..1]r+0;r+0;c+0 ~b val=[38..1]NEW ~b end=38 | ~w log=[2..39]r+0;r+0;c+0 ~w val=[2..39]NEW ~w end=38 | ~b2 log=[38..1]r+0;r+0;c+0 ~b2 val=[38..1]NEW ~b2 end=38 | ~');
    end;

    [Test]
    procedure LT_OW_40()
    begin
        OW(40, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0;r+0;r+0;c+0 ~w val=[2..40]OLD ~w end=39 | ~b log=[39..1]r+0;r+0;c+0 ~b val=[39..1]OLD ~b end=39 | ~');
    end;

    [Test]
    procedure LT_LA_40()
    begin
        LA(40, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@40 | r20..40;c0;r40;r40;c40~b log=[39..1]r+0;r+0;c+0 ~b val=[39..1]OLD ~b end=39 | ~w log=[2..40]r+0;r+0;c+0 ~w val=[2..40]OLD ~w end=39 | ~');
    end;

    [Test]
    procedure LT_ST_f_40()
    begin
        ST(40, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0;r+0;r+0;c+0 ~w val=[2..40]NEW ~w end=39 | ~b2 log=[39..1]r+0;r+0;c+0 ~b2 val=[39..1]NEW ~b2 end=39 | ~');
    end;

    [Test]
    procedure LT_ST_last_40()
    begin
        ST(40, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@40 | r20..40;c0;r40;r40;c40~b log=[39..1]r+0;r+0;c+0 ~b val=[39..1]NEW ~b end=39 | ~w log=[2..40]r+0;r+0;c+0 ~w val=[2..40]NEW ~w end=39 | ~b2 log=[39..1]r+0;r+0;c+0 ~b2 val=[39..1]NEW ~b2 end=39 | ~');
    end;

    [Test]
    procedure LT_OW_41()
    begin
        OW(41, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+1;r+0;r+0;c+0 [41]r+0;r+0;c+0 ~w val=[2..41]OLD ~w end=40 | ~b log=[40..1]r+0;r+0;c+0 ~b val=[40..1]OLD ~b end=40 | ~');
    end;

    [Test]
    procedure LT_LA_41()
    begin
        LA(41, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@41 | r20..41;c0;r41;r41;c41~b log=[40..1]r+0;r+0;c+0 ~b val=[40..1]OLD ~b end=40 | ~w log=[2..41]r+0;r+0;c+0 ~w val=[2..41]OLD ~w end=40 | ~');
    end;

    [Test]
    procedure LT_ST_f_41()
    begin
        ST(41, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+1;r+0;r+0;c+0 [41]r+0;r+0;c+0 ~w val=[2..41]NEW ~w end=40 | ~b2 log=[40..1]r+0;r+0;c+0 ~b2 val=[40..1]NEW ~b2 end=40 | ~');
    end;

    [Test]
    procedure LT_ST_last_41()
    begin
        ST(41, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@41 | r20..41;c0;r41;r41;c41~b log=[40..1]r+0;r+0;c+0 ~b val=[40..1]NEW ~b end=40 | ~w log=[2..41]r+0;r+0;c+0 ~w val=[2..41]NEW ~w end=40 | ~b2 log=[40..1]r+0;r+0;c+0 ~b2 val=[40..1]NEW ~b2 end=40 | ~');
    end;

    [Test]
    procedure LT_OW_60()
    begin
        OW(60, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+20;r+0;r+0;c+0 [41..59]r+0;r+0;c+0 [60]r+0;r+0;r+0;c+0 ~w val=[2..60]OLD ~w end=59 | ~b log=[59..1]r+0;r+0;c+0 ~b val=[59..1]OLD ~b end=59 | ~');
    end;

    [Test]
    procedure LT_LA_60()
    begin
        LA(60, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@60 | r20..60;c0;r60;r60;c60~b log=[59..1]r+0;r+0;c+0 ~b val=[59..1]OLD ~b end=59 | ~w log=[2..60]r+0;r+0;c+0 ~w val=[2..60]OLD ~w end=59 | ~');
    end;

    [Test]
    procedure LT_ST_f_60()
    begin
        ST(60, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+20;r+0;r+0;c+0 [41..59]r+0;r+0;c+0 [60]r+0;r+0;r+0;c+0 ~w val=[2..60]NEW ~w end=59 | ~b2 log=[59..1]r+0;r+0;c+0 ~b2 val=[59..1]NEW ~b2 end=59 | ~');
    end;

    [Test]
    procedure LT_ST_last_60()
    begin
        ST(60, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@60 | r20..60;c0;r60;r60;c60~b log=[59..1]r+0;r+0;c+0 ~b val=[59..1]NEW ~b end=59 | ~w log=[2..60]r+0;r+0;c+0 ~w val=[2..60]NEW ~w end=59 | ~b2 log=[59..1]r+0;r+0;c+0 ~b2 val=[59..1]NEW ~b2 end=59 | ~');
    end;

    [Test]
    procedure LT_OW_100()
    begin
        OW(100, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+20;r+0;r+0;c+0 [41..59]r+0;r+0;c+0 [60]r+0..+20;r+0;r+0;c+0 [61..79]r+0;r+0;c+0 [80]r+0..+20;r+0;r+0;c+0 [81..99]r+0;r+0;c+0 [100]r+0;r+0;r+0;c+0 ~w val=[2..100]OLD ~w end=99 | ~b log=[99..1]r+0;r+0;c+0 ~b val=[99..1]OLD ~b end=99 | ~');
    end;

    [Test]
    procedure LT_LA_100()
    begin
        LA(100, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@100 | r20..100;c0;r100;r100;c100~b log=[99..1]r+0;r+0;c+0 ~b val=[99..1]OLD ~b end=99 | ~w log=[2..100]r+0;r+0;c+0 ~w val=[2..100]OLD ~w end=99 | ~');
    end;

    [Test]
    procedure LT_ST_f_100()
    begin
        ST(100, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+20;r+0;r+0;c+0 [41..59]r+0;r+0;c+0 [60]r+0..+20;r+0;r+0;c+0 [61..79]r+0;r+0;c+0 [80]r+0..+20;r+0;r+0;c+0 [81..99]r+0;r+0;c+0 [100]r+0;r+0;r+0;c+0 ~w val=[2..100]NEW ~w end=99 | ~b2 log=[99..1]r+0;r+0;c+0 ~b2 val=[99..1]NEW ~b2 end=99 | ~');
    end;

    [Test]
    procedure LT_ST_last_100()
    begin
        ST(100, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@100 | r20..100;c0;r100;r100;c100~b log=[99..1]r+0;r+0;c+0 ~b val=[99..1]NEW ~b end=99 | ~w log=[2..100]r+0;r+0;c+0 ~w val=[2..100]NEW ~w end=99 | ~b2 log=[99..1]r+0;r+0;c+0 ~b2 val=[99..1]NEW ~b2 end=99 | ~');
    end;

    [Test]
    procedure LT_OW_200()
    begin
        OW(200, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+20;r+0;r+0;c+0 [41..59]r+0;r+0;c+0 [60]r+0..+20;r+0;r+0;c+0 [61..79]r+0;r+0;c+0 [80]r+0..+20;r+0;r+0;c+0 [81..99]r+0;r+0;c+0 [100]r+0..+20;r+0;r+0;c+0 [101..119]r+0;r+0;c+0 [120]r+0..+20;r+0;r+0;c+0 [121..139]r+0;r+0;c+0 [140]r+0..+20;r+0;r+0;c+0 [141..159]r+0;r+0;c+0 [160]r+0..+20;r+0;r+0;c+0 [161..179]r+0;r+0;c+0 [180]r+0..+20;r+0;r+0;c+0 [181..199]r+0;r+0;c+0 [200]r+0;r+0;r+0;c+0 ~w val=[2..200]OLD ~w end=199 | ~b log=[199..1]r+0;r+0;c+0 ~b val=[199..1]OLD ~b end=199 | ~');
    end;

    [Test]
    procedure LT_LA_200()
    begin
        LA(200, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@200 | r20..200;c0;r200;r200;c200~b log=[199..1]r+0;r+0;c+0 ~b val=[199..1]OLD ~b end=199 | ~w log=[2..200]r+0;r+0;c+0 ~w val=[2..200]OLD ~w end=199 | ~');
    end;

    [Test]
    procedure LT_ST_f_200()
    begin
        ST(200, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+20;r+0;r+0;c+0 [41..59]r+0;r+0;c+0 [60]r+0..+20;r+0;r+0;c+0 [61..79]r+0;r+0;c+0 [80]r+0..+20;r+0;r+0;c+0 [81..99]r+0;r+0;c+0 [100]r+0..+20;r+0;r+0;c+0 [101..119]r+0;r+0;c+0 [120]r+0..+20;r+0;r+0;c+0 [121..139]r+0;r+0;c+0 [140]r+0..+20;r+0;r+0;c+0 [141..159]r+0;r+0;c+0 [160]r+0..+20;r+0;r+0;c+0 [161..179]r+0;r+0;c+0 [180]r+0..+20;r+0;r+0;c+0 [181..199]r+0;r+0;c+0 [200]r+0;r+0;r+0;c+0 ~w val=[2..200]NEW ~w end=199 | ~b2 log=[199..1]r+0;r+0;c+0 ~b2 val=[199..1]NEW ~b2 end=199 | ~');
    end;

    [Test]
    procedure LT_ST_last_200()
    begin
        ST(200, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@200 | r20..200;c0;r200;r200;c200~b log=[199..1]r+0;r+0;c+0 ~b val=[199..1]NEW ~b end=199 | ~w log=[2..200]r+0;r+0;c+0 ~w val=[2..200]NEW ~w end=199 | ~b2 log=[199..1]r+0;r+0;c+0 ~b2 val=[199..1]NEW ~b2 end=199 | ~');
    end;
}

codeunit 94861 "W LN"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "W Check";
        Log: Codeunit "W Trace";

    local procedure Initialize(N: Integer)
    var
        Line: Record "W Line";
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to N do begin
            Line."Head No." := 'H2';
            Line."No." := I;
            Line.Val := 'OLD';
            Line.Insert();
        end;
        Commit();
        Log.Reset();
        Observer.Reset();
    end;

    local procedure DbModAll()
    var
        Line: Record "W Line";
    begin
        Line.ModifyAll(Val, 'NEW');
        Commit();
    end;

    local procedure Open(var Pg: TestPage "W List N"; N: Integer)
    begin
        Initialize(N);
        Pg.OpenEdit();
        Observer.Observe('open', Log.Take(0));
        Rd(Pg, 'rd');
    end;

    local procedure Rd(var Pg: TestPage "W List N"; Name: Text)
    begin
        Observer.Observe(Name, Pg.Val.Value() + '@' + Pg."No.".Value() + ' | ' + Log.Take(0));
    end;

    local procedure Walk(var Pg: TestPage "W List N"; Name: Text; Forward: Boolean)
    var
        Line: Record "W Line";
        Pos: Integer;
        Steps: Integer;
        Moved: Boolean;
    begin
        Line.FindLast();
        Log.RleReset();
        Evaluate(Pos, Pg."No.".Value());
        Moved := true;
        while Moved and not (Forward and (Pos = Line."No.")) do begin
            if Forward then
                Moved := Pg.Next()
            else
                Moved := Pg.Previous();
            if Moved then begin
                Evaluate(Pos, Pg."No.".Value());
                Log.Rle(1, Pos, Log.Take(Pos));
                Log.Rle(2, Pos, Pg.Val.Value());
                Steps += 1;
            end;
        end;
        Observer.Observe(Name + ' log', Log.RleTake(1));
        Observer.Observe(Name + ' val', Log.RleTake(2));
        Observer.Observe(Name + ' end', Format(Steps) + ' | ' + Log.Take(0));
    end;

    local procedure OW(N: Integer; Expected: Text)
    var
        Pg: TestPage "W List N";
    begin
        Open(Pg, N);
        Walk(Pg, 'w', true);
        Walk(Pg, 'b', false);
        Observer.Finish(Expected);
    end;

    local procedure LA(N: Integer; Expected: Text)
    var
        Pg: TestPage "W List N";
    begin
        Open(Pg, N);
        Pg.Last();
        Rd(Pg, 'stand');
        Walk(Pg, 'b', false);
        Walk(Pg, 'w', true);
        Observer.Finish(Expected);
    end;

    local procedure ST(N: Integer; AtLast: Boolean; Expected: Text)
    var
        Pg: TestPage "W List N";
    begin
        Open(Pg, N);
        if AtLast then
            Pg.Last();
        Rd(Pg, 'stand');
        DbModAll();
        Walk(Pg, 'b', false);
        Walk(Pg, 'w', true);
        Walk(Pg, 'b2', false);
        Observer.Finish(Expected);
    end;

    [Test]
    procedure LN_OW_1()
    begin
        OW(1, 'open=~rd=OLD@1 | ~w log=~w val=~w end=0 | ~b log=~b val=~b end=0 | ~');
    end;

    [Test]
    procedure LN_LA_1()
    begin
        LA(1, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=~w val=~w end=0 | ~');
    end;

    [Test]
    procedure LN_OW_19()
    begin
        OW(19, 'open=~rd=OLD@1 | ~w log=[2..19] ~w val=[2..19]OLD ~w end=18 | ~b log=[18..1] ~b val=[18..1]OLD ~b end=18 | ~');
    end;

    [Test]
    procedure LN_LA_19()
    begin
        LA(19, 'open=~rd=OLD@1 | ~stand=OLD@19 | ~b log=[18..1] ~b val=[18..1]OLD ~b end=18 | ~w log=[2..19] ~w val=[2..19]OLD ~w end=18 | ~');
    end;

    [Test]
    procedure LN_ST_f_19()
    begin
        ST(19, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19] ~w val=[2..19]OLD ~w end=18 | ~b2 log=[18..1] ~b2 val=[18..1]OLD ~b2 end=18 | ~');
    end;

    [Test]
    procedure LN_ST_last_19()
    begin
        ST(19, true, 'open=~rd=OLD@1 | ~stand=OLD@19 | ~b log=[18..1] ~b val=[18..1]OLD ~b end=18 | ~w log=[2..19] ~w val=[2..19]OLD ~w end=18 | ~b2 log=[18..1] ~b2 val=[18..1]OLD ~b2 end=18 | ~');
    end;

    [Test]
    procedure LN_OW_20()
    begin
        OW(20, 'open=~rd=OLD@1 | ~w log=[2..20] ~w val=[2..20]OLD ~w end=19 | ~b log=[19..1] ~b val=[19..1]OLD ~b end=19 | ~');
    end;

    [Test]
    procedure LN_LA_20()
    begin
        LA(20, 'open=~rd=OLD@1 | ~stand=OLD@20 | ~b log=[19..1] ~b val=[19..1]OLD ~b end=19 | ~w log=[2..20] ~w val=[2..20]OLD ~w end=19 | ~');
    end;

    [Test]
    procedure LN_ST_f_20()
    begin
        ST(20, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..20] ~w val=[2..20]OLD ~w end=19 | ~b2 log=[19..1] ~b2 val=[19..1]OLD ~b2 end=19 | ~');
    end;

    [Test]
    procedure LN_ST_last_20()
    begin
        ST(20, true, 'open=~rd=OLD@1 | ~stand=OLD@20 | ~b log=[19..1] ~b val=[19..1]OLD ~b end=19 | ~w log=[2..20] ~w val=[2..20]OLD ~w end=19 | ~b2 log=[19..1] ~b2 val=[19..1]OLD ~b2 end=19 | ~');
    end;

    [Test]
    procedure LN_OW_21()
    begin
        OW(21, 'open=~rd=OLD@1 | ~w log=[2..21] ~w val=[2..21]OLD ~w end=20 | ~b log=[20..1] ~b val=[20..1]OLD ~b end=20 | ~');
    end;

    [Test]
    procedure LN_LA_21()
    begin
        LA(21, 'open=~rd=OLD@1 | ~stand=OLD@21 | ~b log=[20..1] ~b val=[20..1]OLD ~b end=20 | ~w log=[2..21] ~w val=[2..21]OLD ~w end=20 | ~');
    end;

    [Test]
    procedure LN_ST_f_21()
    begin
        ST(21, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..21] ~w val=[2..20]OLD [21]NEW ~w end=20 | ~b2 log=[20..1] ~b2 val=[20..1]OLD ~b2 end=20 | ~');
    end;

    [Test]
    procedure LN_ST_last_21()
    begin
        ST(21, true, 'open=~rd=OLD@1 | ~stand=OLD@21 | ~b log=[20..1] ~b val=[20..1]OLD ~b end=20 | ~w log=[2..21] ~w val=[2..21]OLD ~w end=20 | ~b2 log=[20..1] ~b2 val=[20..1]OLD ~b2 end=20 | ~');
    end;

    [Test]
    procedure LN_OW_39()
    begin
        OW(39, 'open=~rd=OLD@1 | ~w log=[2..39] ~w val=[2..39]OLD ~w end=38 | ~b log=[38..1] ~b val=[38..1]OLD ~b end=38 | ~');
    end;

    [Test]
    procedure LN_LA_39()
    begin
        LA(39, 'open=~rd=OLD@1 | ~stand=OLD@39 | ~b log=[38..1] ~b val=[38..1]OLD ~b end=38 | ~w log=[2..39] ~w val=[2..39]OLD ~w end=38 | ~');
    end;

    [Test]
    procedure LN_ST_f_39()
    begin
        ST(39, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..39] ~w val=[2..20]OLD [21..39]NEW ~w end=38 | ~b2 log=[38..1] ~b2 val=[38..21]NEW [20..1]OLD ~b2 end=38 | ~');
    end;

    [Test]
    procedure LN_ST_last_39()
    begin
        ST(39, true, 'open=~rd=OLD@1 | ~stand=OLD@39 | ~b log=[38..1] ~b val=[38..1]OLD ~b end=38 | ~w log=[2..39] ~w val=[2..39]OLD ~w end=38 | ~b2 log=[38..1] ~b2 val=[38..1]OLD ~b2 end=38 | ~');
    end;

    [Test]
    procedure LN_OW_40()
    begin
        OW(40, 'open=~rd=OLD@1 | ~w log=[2..40] ~w val=[2..40]OLD ~w end=39 | ~b log=[39..1] ~b val=[39..1]OLD ~b end=39 | ~');
    end;

    [Test]
    procedure LN_LA_40()
    begin
        LA(40, 'open=~rd=OLD@1 | ~stand=OLD@40 | ~b log=[39..1] ~b val=[39..1]OLD ~b end=39 | ~w log=[2..40] ~w val=[2..40]OLD ~w end=39 | ~');
    end;

    [Test]
    procedure LN_ST_f_40()
    begin
        ST(40, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..40] ~w val=[2..20]OLD [21..40]NEW ~w end=39 | ~b2 log=[39..1] ~b2 val=[39..21]NEW [20..1]OLD ~b2 end=39 | ~');
    end;

    [Test]
    procedure LN_ST_last_40()
    begin
        ST(40, true, 'open=~rd=OLD@1 | ~stand=OLD@40 | ~b log=[39..1] ~b val=[39..1]OLD ~b end=39 | ~w log=[2..40] ~w val=[2..40]OLD ~w end=39 | ~b2 log=[39..1] ~b2 val=[39..1]OLD ~b2 end=39 | ~');
    end;

    [Test]
    procedure LN_OW_41()
    begin
        OW(41, 'open=~rd=OLD@1 | ~w log=[2..41] ~w val=[2..41]OLD ~w end=40 | ~b log=[40..1] ~b val=[40..1]OLD ~b end=40 | ~');
    end;

    [Test]
    procedure LN_LA_41()
    begin
        LA(41, 'open=~rd=OLD@1 | ~stand=OLD@41 | ~b log=[40..1] ~b val=[40..1]OLD ~b end=40 | ~w log=[2..41] ~w val=[2..41]OLD ~w end=40 | ~');
    end;

    [Test]
    procedure LN_ST_f_41()
    begin
        ST(41, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..41] ~w val=[2..20]OLD [21..41]NEW ~w end=40 | ~b2 log=[40..1] ~b2 val=[40..21]NEW [20..1]OLD ~b2 end=40 | ~');
    end;

    [Test]
    procedure LN_ST_last_41()
    begin
        ST(41, true, 'open=~rd=OLD@1 | ~stand=OLD@41 | ~b log=[40..1] ~b val=[40..1]OLD ~b end=40 | ~w log=[2..41] ~w val=[2..41]OLD ~w end=40 | ~b2 log=[40..1] ~b2 val=[40..1]OLD ~b2 end=40 | ~');
    end;

    [Test]
    procedure LN_OW_60()
    begin
        OW(60, 'open=~rd=OLD@1 | ~w log=[2..60] ~w val=[2..60]OLD ~w end=59 | ~b log=[59..1] ~b val=[59..1]OLD ~b end=59 | ~');
    end;

    [Test]
    procedure LN_LA_60()
    begin
        LA(60, 'open=~rd=OLD@1 | ~stand=OLD@60 | ~b log=[59..1] ~b val=[59..1]OLD ~b end=59 | ~w log=[2..60] ~w val=[2..60]OLD ~w end=59 | ~');
    end;

    [Test]
    procedure LN_ST_f_60()
    begin
        ST(60, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..60] ~w val=[2..20]OLD [21..60]NEW ~w end=59 | ~b2 log=[59..1] ~b2 val=[59..21]NEW [20..1]OLD ~b2 end=59 | ~');
    end;

    [Test]
    procedure LN_ST_last_60()
    begin
        ST(60, true, 'open=~rd=OLD@1 | ~stand=OLD@60 | ~b log=[59..1] ~b val=[59..1]OLD ~b end=59 | ~w log=[2..60] ~w val=[2..60]OLD ~w end=59 | ~b2 log=[59..1] ~b2 val=[59..1]OLD ~b2 end=59 | ~');
    end;

    [Test]
    procedure LN_OW_100()
    begin
        OW(100, 'open=~rd=OLD@1 | ~w log=[2..100] ~w val=[2..100]OLD ~w end=99 | ~b log=[99..1] ~b val=[99..1]OLD ~b end=99 | ~');
    end;

    [Test]
    procedure LN_LA_100()
    begin
        LA(100, 'open=~rd=OLD@1 | ~stand=OLD@100 | ~b log=[99..1] ~b val=[99..1]OLD ~b end=99 | ~w log=[2..100] ~w val=[2..100]OLD ~w end=99 | ~');
    end;

    [Test]
    procedure LN_ST_f_100()
    begin
        ST(100, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..100] ~w val=[2..20]OLD [21..100]NEW ~w end=99 | ~b2 log=[99..1] ~b2 val=[99..21]NEW [20..1]OLD ~b2 end=99 | ~');
    end;

    [Test]
    procedure LN_ST_last_100()
    begin
        ST(100, true, 'open=~rd=OLD@1 | ~stand=OLD@100 | ~b log=[99..1] ~b val=[99..1]OLD ~b end=99 | ~w log=[2..100] ~w val=[2..100]OLD ~w end=99 | ~b2 log=[99..1] ~b2 val=[99..1]OLD ~b2 end=99 | ~');
    end;

    [Test]
    procedure LN_OW_200()
    begin
        OW(200, 'open=~rd=OLD@1 | ~w log=[2..200] ~w val=[2..200]OLD ~w end=199 | ~b log=[199..1] ~b val=[199..1]OLD ~b end=199 | ~');
    end;

    [Test]
    procedure LN_LA_200()
    begin
        LA(200, 'open=~rd=OLD@1 | ~stand=OLD@200 | ~b log=[199..1] ~b val=[199..1]OLD ~b end=199 | ~w log=[2..200] ~w val=[2..200]OLD ~w end=199 | ~');
    end;

    [Test]
    procedure LN_ST_f_200()
    begin
        ST(200, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..200] ~w val=[2..20]OLD [21..200]NEW ~w end=199 | ~b2 log=[199..1] ~b2 val=[199..21]NEW [20..1]OLD ~b2 end=199 | ~');
    end;

    [Test]
    procedure LN_ST_last_200()
    begin
        ST(200, true, 'open=~rd=OLD@1 | ~stand=OLD@200 | ~b log=[199..1] ~b val=[199..1]OLD ~b end=199 | ~w log=[2..200] ~w val=[2..200]OLD ~w end=199 | ~b2 log=[199..1] ~b2 val=[199..1]OLD ~b2 end=199 | ~');
    end;
}

codeunit 94862 "W PT"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "W Check";
        Log: Codeunit "W Trace";

    local procedure Initialize(N: Integer)
    var
        Line: Record "W Line";
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to N do begin
            Line."Head No." := 'H2';
            Line."No." := I;
            Line.Val := 'OLD';
            Line.Insert();
        end;
        Commit();
        Log.Reset();
        Observer.Reset();
    end;

    local procedure DbModAll()
    var
        Line: Record "W Line";
    begin
        Line.ModifyAll(Val, 'NEW');
        Commit();
    end;

    local procedure Open(var Pg: TestPage "W Part T"; N: Integer)
    begin
        Initialize(N);
        Pg.OpenEdit();
        Observer.Observe('open', Log.Take(0));
        Rd(Pg, 'rd');
    end;

    local procedure Rd(var Pg: TestPage "W Part T"; Name: Text)
    begin
        Observer.Observe(Name, Pg.Val.Value() + '@' + Pg."No.".Value() + ' | ' + Log.Take(0));
    end;

    local procedure Walk(var Pg: TestPage "W Part T"; Name: Text; Forward: Boolean)
    var
        Line: Record "W Line";
        Pos: Integer;
        Steps: Integer;
        Moved: Boolean;
    begin
        Line.FindLast();
        Log.RleReset();
        Evaluate(Pos, Pg."No.".Value());
        Moved := true;
        while Moved and not (Forward and (Pos = Line."No.")) do begin
            if Forward then
                Moved := Pg.Next()
            else
                Moved := Pg.Previous();
            if Moved then begin
                Evaluate(Pos, Pg."No.".Value());
                Log.Rle(1, Pos, Log.Take(Pos));
                Log.Rle(2, Pos, Pg.Val.Value());
                Steps += 1;
            end;
        end;
        Observer.Observe(Name + ' log', Log.RleTake(1));
        Observer.Observe(Name + ' val', Log.RleTake(2));
        Observer.Observe(Name + ' end', Format(Steps) + ' | ' + Log.Take(0));
    end;

    local procedure OW(N: Integer; Expected: Text)
    var
        Pg: TestPage "W Part T";
    begin
        Open(Pg, N);
        Walk(Pg, 'w', true);
        Walk(Pg, 'b', false);
        Observer.Finish(Expected);
    end;

    local procedure LA(N: Integer; Expected: Text)
    var
        Pg: TestPage "W Part T";
    begin
        Open(Pg, N);
        Pg.Last();
        Rd(Pg, 'stand');
        Walk(Pg, 'b', false);
        Walk(Pg, 'w', true);
        Observer.Finish(Expected);
    end;

    local procedure ST(N: Integer; AtLast: Boolean; Expected: Text)
    var
        Pg: TestPage "W Part T";
    begin
        Open(Pg, N);
        if AtLast then
            Pg.Last();
        Rd(Pg, 'stand');
        DbModAll();
        Walk(Pg, 'b', false);
        Walk(Pg, 'w', true);
        Walk(Pg, 'b2', false);
        Observer.Finish(Expected);
    end;

    [Test]
    procedure PT_OW_1()
    begin
        OW(1, 'open=r1;r1;c1~rd=OLD@1 | ~w log=~w val=~w end=0 | ~b log=~b val=~b end=0 | ~');
    end;

    [Test]
    procedure PT_LA_1()
    begin
        LA(1, 'open=r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | c0;r1;r1;c1~b log=~b val=~b end=0 | ~w log=~w val=~w end=0 | ~');
    end;

    [Test]
    procedure PT_OW_19()
    begin
        OW(19, 'open=r1..19;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 ~w val=[2..19]OLD ~w end=18 | ~b log=[18..1]r+0;r+0;c+0 ~b val=[18..1]OLD ~b end=18 | ~');
    end;

    [Test]
    procedure PT_LA_19()
    begin
        LA(19, 'open=r1..19;r1;r1;c1~rd=OLD@1 | ~stand=OLD@19 | c0;r19;r19;c19~b log=[18..1]r+0;r+0;c+0 ~b val=[18..1]OLD ~b end=18 | ~w log=[2..19]r+0;r+0;c+0 ~w val=[2..19]OLD ~w end=18 | ~');
    end;

    [Test]
    procedure PT_ST_f_19()
    begin
        ST(19, false, 'open=r1..19;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 ~w val=[2..19]NEW ~w end=18 | ~b2 log=[18..1]r+0;r+0;c+0 ~b2 val=[18..1]NEW ~b2 end=18 | ~');
    end;

    [Test]
    procedure PT_ST_last_19()
    begin
        ST(19, true, 'open=r1..19;r1;r1;c1~rd=OLD@1 | ~stand=OLD@19 | c0;r19;r19;c19~b log=[18..1]r+0;r+0;c+0 ~b val=[18..1]NEW ~b end=18 | ~w log=[2..19]r+0;r+0;c+0 ~w val=[2..19]NEW ~w end=18 | ~b2 log=[18..1]r+0;r+0;c+0 ~b2 val=[18..1]NEW ~b2 end=18 | ~');
    end;

    [Test]
    procedure PT_OW_20()
    begin
        OW(20, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..20]r+0;r+0;c+0 ~w val=[2..20]OLD ~w end=19 | ~b log=[19..1]r+0;r+0;c+0 ~b val=[19..1]OLD ~b end=19 | ~');
    end;

    [Test]
    procedure PT_LA_20()
    begin
        LA(20, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@20 | c0;r20;r20;c20~b log=[19..1]r+0;r+0;c+0 ~b val=[19..1]OLD ~b end=19 | ~w log=[2..20]r+0;r+0;c+0 ~w val=[2..20]OLD ~w end=19 | ~');
    end;

    [Test]
    procedure PT_ST_f_20()
    begin
        ST(20, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..20]r+0;r+0;c+0 ~w val=[2..20]NEW ~w end=19 | ~b2 log=[19..1]r+0;r+0;c+0 ~b2 val=[19..1]NEW ~b2 end=19 | ~');
    end;

    [Test]
    procedure PT_ST_last_20()
    begin
        ST(20, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@20 | c0;r20;r20;c20~b log=[19..1]r+0;r+0;c+0 ~b val=[19..1]NEW ~b end=19 | ~w log=[2..20]r+0;r+0;c+0 ~w val=[2..20]NEW ~w end=19 | ~b2 log=[19..1]r+0;r+0;c+0 ~b2 val=[19..1]NEW ~b2 end=19 | ~');
    end;

    [Test]
    procedure PT_OW_21()
    begin
        OW(21, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+1;r+0;r+0;c+0 [21]r+0;r+0;c+0 ~w val=[2..21]OLD ~w end=20 | ~b log=[20..1]r+0;r+0;c+0 ~b val=[20..1]OLD ~b end=20 | ~');
    end;

    [Test]
    procedure PT_LA_21()
    begin
        LA(21, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@21 | r20..21;c0;r21;r21;c21~b log=[20..1]r+0;r+0;c+0 ~b val=[20..1]OLD ~b end=20 | ~w log=[2..21]r+0;r+0;c+0 ~w val=[2..21]OLD ~w end=20 | ~');
    end;

    [Test]
    procedure PT_ST_f_21()
    begin
        ST(21, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+1;r+0;r+0;c+0 [21]r+0;r+0;c+0 ~w val=[2..21]NEW ~w end=20 | ~b2 log=[20..1]r+0;r+0;c+0 ~b2 val=[20..1]NEW ~b2 end=20 | ~');
    end;

    [Test]
    procedure PT_ST_last_21()
    begin
        ST(21, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@21 | r20..21;c0;r21;r21;c21~b log=[20..1]r+0;r+0;c+0 ~b val=[20..1]NEW ~b end=20 | ~w log=[2..21]r+0;r+0;c+0 ~w val=[2..21]NEW ~w end=20 | ~b2 log=[20..1]r+0;r+0;c+0 ~b2 val=[20..1]NEW ~b2 end=20 | ~');
    end;

    [Test]
    procedure PT_OW_39()
    begin
        OW(39, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+19;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 ~w val=[2..39]OLD ~w end=38 | ~b log=[38..1]r+0;r+0;c+0 ~b val=[38..1]OLD ~b end=38 | ~');
    end;

    [Test]
    procedure PT_LA_39()
    begin
        LA(39, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@39 | r20..39;c0;r39;r39;c39~b log=[38..1]r+0;r+0;c+0 ~b val=[38..1]OLD ~b end=38 | ~w log=[2..39]r+0;r+0;c+0 ~w val=[2..39]OLD ~w end=38 | ~');
    end;

    [Test]
    procedure PT_ST_f_39()
    begin
        ST(39, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+19;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 ~w val=[2..39]NEW ~w end=38 | ~b2 log=[38..1]r+0;r+0;c+0 ~b2 val=[38..1]NEW ~b2 end=38 | ~');
    end;

    [Test]
    procedure PT_ST_last_39()
    begin
        ST(39, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@39 | r20..39;c0;r39;r39;c39~b log=[38..1]r+0;r+0;c+0 ~b val=[38..1]NEW ~b end=38 | ~w log=[2..39]r+0;r+0;c+0 ~w val=[2..39]NEW ~w end=38 | ~b2 log=[38..1]r+0;r+0;c+0 ~b2 val=[38..1]NEW ~b2 end=38 | ~');
    end;

    [Test]
    procedure PT_OW_40()
    begin
        OW(40, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0;r+0;r+0;c+0 ~w val=[2..40]OLD ~w end=39 | ~b log=[39..1]r+0;r+0;c+0 ~b val=[39..1]OLD ~b end=39 | ~');
    end;

    [Test]
    procedure PT_LA_40()
    begin
        LA(40, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@40 | r20..40;c0;r40;r40;c40~b log=[39..1]r+0;r+0;c+0 ~b val=[39..1]OLD ~b end=39 | ~w log=[2..40]r+0;r+0;c+0 ~w val=[2..40]OLD ~w end=39 | ~');
    end;

    [Test]
    procedure PT_ST_f_40()
    begin
        ST(40, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0;r+0;r+0;c+0 ~w val=[2..40]NEW ~w end=39 | ~b2 log=[39..1]r+0;r+0;c+0 ~b2 val=[39..1]NEW ~b2 end=39 | ~');
    end;

    [Test]
    procedure PT_ST_last_40()
    begin
        ST(40, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@40 | r20..40;c0;r40;r40;c40~b log=[39..1]r+0;r+0;c+0 ~b val=[39..1]NEW ~b end=39 | ~w log=[2..40]r+0;r+0;c+0 ~w val=[2..40]NEW ~w end=39 | ~b2 log=[39..1]r+0;r+0;c+0 ~b2 val=[39..1]NEW ~b2 end=39 | ~');
    end;

    [Test]
    procedure PT_OW_41()
    begin
        OW(41, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+1;r+0;r+0;c+0 [41]r+0;r+0;c+0 ~w val=[2..41]OLD ~w end=40 | ~b log=[40..1]r+0;r+0;c+0 ~b val=[40..1]OLD ~b end=40 | ~');
    end;

    [Test]
    procedure PT_LA_41()
    begin
        LA(41, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@41 | r20..41;c0;r41;r41;c41~b log=[40..1]r+0;r+0;c+0 ~b val=[40..1]OLD ~b end=40 | ~w log=[2..41]r+0;r+0;c+0 ~w val=[2..41]OLD ~w end=40 | ~');
    end;

    [Test]
    procedure PT_ST_f_41()
    begin
        ST(41, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+1;r+0;r+0;c+0 [41]r+0;r+0;c+0 ~w val=[2..41]NEW ~w end=40 | ~b2 log=[40..1]r+0;r+0;c+0 ~b2 val=[40..1]NEW ~b2 end=40 | ~');
    end;

    [Test]
    procedure PT_ST_last_41()
    begin
        ST(41, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@41 | r20..41;c0;r41;r41;c41~b log=[40..1]r+0;r+0;c+0 ~b val=[40..1]NEW ~b end=40 | ~w log=[2..41]r+0;r+0;c+0 ~w val=[2..41]NEW ~w end=40 | ~b2 log=[40..1]r+0;r+0;c+0 ~b2 val=[40..1]NEW ~b2 end=40 | ~');
    end;

    [Test]
    procedure PT_OW_60()
    begin
        OW(60, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+20;r+0;r+0;c+0 [41..59]r+0;r+0;c+0 [60]r+0;r+0;r+0;c+0 ~w val=[2..60]OLD ~w end=59 | ~b log=[59..1]r+0;r+0;c+0 ~b val=[59..1]OLD ~b end=59 | ~');
    end;

    [Test]
    procedure PT_LA_60()
    begin
        LA(60, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@60 | r20..60;c0;r60;r60;c60~b log=[59..1]r+0;r+0;c+0 ~b val=[59..1]OLD ~b end=59 | ~w log=[2..60]r+0;r+0;c+0 ~w val=[2..60]OLD ~w end=59 | ~');
    end;

    [Test]
    procedure PT_ST_f_60()
    begin
        ST(60, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+20;r+0;r+0;c+0 [41..59]r+0;r+0;c+0 [60]r+0;r+0;r+0;c+0 ~w val=[2..60]NEW ~w end=59 | ~b2 log=[59..1]r+0;r+0;c+0 ~b2 val=[59..1]NEW ~b2 end=59 | ~');
    end;

    [Test]
    procedure PT_ST_last_60()
    begin
        ST(60, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@60 | r20..60;c0;r60;r60;c60~b log=[59..1]r+0;r+0;c+0 ~b val=[59..1]NEW ~b end=59 | ~w log=[2..60]r+0;r+0;c+0 ~w val=[2..60]NEW ~w end=59 | ~b2 log=[59..1]r+0;r+0;c+0 ~b2 val=[59..1]NEW ~b2 end=59 | ~');
    end;

    [Test]
    procedure PT_OW_100()
    begin
        OW(100, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+20;r+0;r+0;c+0 [41..59]r+0;r+0;c+0 [60]r+0..+20;r+0;r+0;c+0 [61..79]r+0;r+0;c+0 [80]r+0..+20;r+0;r+0;c+0 [81..99]r+0;r+0;c+0 [100]r+0;r+0;r+0;c+0 ~w val=[2..100]OLD ~w end=99 | ~b log=[99..1]r+0;r+0;c+0 ~b val=[99..1]OLD ~b end=99 | ~');
    end;

    [Test]
    procedure PT_LA_100()
    begin
        LA(100, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@100 | r20..100;c0;r100;r100;c100~b log=[99..1]r+0;r+0;c+0 ~b val=[99..1]OLD ~b end=99 | ~w log=[2..100]r+0;r+0;c+0 ~w val=[2..100]OLD ~w end=99 | ~');
    end;

    [Test]
    procedure PT_ST_f_100()
    begin
        ST(100, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+20;r+0;r+0;c+0 [41..59]r+0;r+0;c+0 [60]r+0..+20;r+0;r+0;c+0 [61..79]r+0;r+0;c+0 [80]r+0..+20;r+0;r+0;c+0 [81..99]r+0;r+0;c+0 [100]r+0;r+0;r+0;c+0 ~w val=[2..100]NEW ~w end=99 | ~b2 log=[99..1]r+0;r+0;c+0 ~b2 val=[99..1]NEW ~b2 end=99 | ~');
    end;

    [Test]
    procedure PT_ST_last_100()
    begin
        ST(100, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@100 | r20..100;c0;r100;r100;c100~b log=[99..1]r+0;r+0;c+0 ~b val=[99..1]NEW ~b end=99 | ~w log=[2..100]r+0;r+0;c+0 ~w val=[2..100]NEW ~w end=99 | ~b2 log=[99..1]r+0;r+0;c+0 ~b2 val=[99..1]NEW ~b2 end=99 | ~');
    end;

    [Test]
    procedure PT_OW_200()
    begin
        OW(200, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+20;r+0;r+0;c+0 [41..59]r+0;r+0;c+0 [60]r+0..+20;r+0;r+0;c+0 [61..79]r+0;r+0;c+0 [80]r+0..+20;r+0;r+0;c+0 [81..99]r+0;r+0;c+0 [100]r+0..+20;r+0;r+0;c+0 [101..119]r+0;r+0;c+0 [120]r+0..+20;r+0;r+0;c+0 [121..139]r+0;r+0;c+0 [140]r+0..+20;r+0;r+0;c+0 [141..159]r+0;r+0;c+0 [160]r+0..+20;r+0;r+0;c+0 [161..179]r+0;r+0;c+0 [180]r+0..+20;r+0;r+0;c+0 [181..199]r+0;r+0;c+0 [200]r+0;r+0;r+0;c+0 ~w val=[2..200]OLD ~w end=199 | ~b log=[199..1]r+0;r+0;c+0 ~b val=[199..1]OLD ~b end=199 | ~');
    end;

    [Test]
    procedure PT_LA_200()
    begin
        LA(200, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@200 | r20..200;c0;r200;r200;c200~b log=[199..1]r+0;r+0;c+0 ~b val=[199..1]OLD ~b end=199 | ~w log=[2..200]r+0;r+0;c+0 ~w val=[2..200]OLD ~w end=199 | ~');
    end;

    [Test]
    procedure PT_ST_f_200()
    begin
        ST(200, false, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19]r+0;r+0;c+0 [20]r+0..+20;r+0;r+0;c+0 [21..39]r+0;r+0;c+0 [40]r+0..+20;r+0;r+0;c+0 [41..59]r+0;r+0;c+0 [60]r+0..+20;r+0;r+0;c+0 [61..79]r+0;r+0;c+0 [80]r+0..+20;r+0;r+0;c+0 [81..99]r+0;r+0;c+0 [100]r+0..+20;r+0;r+0;c+0 [101..119]r+0;r+0;c+0 [120]r+0..+20;r+0;r+0;c+0 [121..139]r+0;r+0;c+0 [140]r+0..+20;r+0;r+0;c+0 [141..159]r+0;r+0;c+0 [160]r+0..+20;r+0;r+0;c+0 [161..179]r+0;r+0;c+0 [180]r+0..+20;r+0;r+0;c+0 [181..199]r+0;r+0;c+0 [200]r+0;r+0;r+0;c+0 ~w val=[2..200]NEW ~w end=199 | ~b2 log=[199..1]r+0;r+0;c+0 ~b2 val=[199..1]NEW ~b2 end=199 | ~');
    end;

    [Test]
    procedure PT_ST_last_200()
    begin
        ST(200, true, 'open=r1..20;r1;r1;c1~rd=OLD@1 | ~stand=OLD@200 | r20..200;c0;r200;r200;c200~b log=[199..1]r+0;r+0;c+0 ~b val=[199..1]NEW ~b end=199 | ~w log=[2..200]r+0;r+0;c+0 ~w val=[2..200]NEW ~w end=199 | ~b2 log=[199..1]r+0;r+0;c+0 ~b2 val=[199..1]NEW ~b2 end=199 | ~');
    end;
}

codeunit 94863 "W PN"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "W Check";
        Log: Codeunit "W Trace";

    local procedure Initialize(N: Integer)
    var
        Line: Record "W Line";
        I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to N do begin
            Line."Head No." := 'H2';
            Line."No." := I;
            Line.Val := 'OLD';
            Line.Insert();
        end;
        Commit();
        Log.Reset();
        Observer.Reset();
    end;

    local procedure DbModAll()
    var
        Line: Record "W Line";
    begin
        Line.ModifyAll(Val, 'NEW');
        Commit();
    end;

    local procedure Open(var Pg: TestPage "W Part N"; N: Integer)
    begin
        Initialize(N);
        Pg.OpenEdit();
        Observer.Observe('open', Log.Take(0));
        Rd(Pg, 'rd');
    end;

    local procedure Rd(var Pg: TestPage "W Part N"; Name: Text)
    begin
        Observer.Observe(Name, Pg.Val.Value() + '@' + Pg."No.".Value() + ' | ' + Log.Take(0));
    end;

    local procedure Walk(var Pg: TestPage "W Part N"; Name: Text; Forward: Boolean)
    var
        Line: Record "W Line";
        Pos: Integer;
        Steps: Integer;
        Moved: Boolean;
    begin
        Line.FindLast();
        Log.RleReset();
        Evaluate(Pos, Pg."No.".Value());
        Moved := true;
        while Moved and not (Forward and (Pos = Line."No.")) do begin
            if Forward then
                Moved := Pg.Next()
            else
                Moved := Pg.Previous();
            if Moved then begin
                Evaluate(Pos, Pg."No.".Value());
                Log.Rle(1, Pos, Log.Take(Pos));
                Log.Rle(2, Pos, Pg.Val.Value());
                Steps += 1;
            end;
        end;
        Observer.Observe(Name + ' log', Log.RleTake(1));
        Observer.Observe(Name + ' val', Log.RleTake(2));
        Observer.Observe(Name + ' end', Format(Steps) + ' | ' + Log.Take(0));
    end;

    local procedure OW(N: Integer; Expected: Text)
    var
        Pg: TestPage "W Part N";
    begin
        Open(Pg, N);
        Walk(Pg, 'w', true);
        Walk(Pg, 'b', false);
        Observer.Finish(Expected);
    end;

    local procedure LA(N: Integer; Expected: Text)
    var
        Pg: TestPage "W Part N";
    begin
        Open(Pg, N);
        Pg.Last();
        Rd(Pg, 'stand');
        Walk(Pg, 'b', false);
        Walk(Pg, 'w', true);
        Observer.Finish(Expected);
    end;

    local procedure ST(N: Integer; AtLast: Boolean; Expected: Text)
    var
        Pg: TestPage "W Part N";
    begin
        Open(Pg, N);
        if AtLast then
            Pg.Last();
        Rd(Pg, 'stand');
        DbModAll();
        Walk(Pg, 'b', false);
        Walk(Pg, 'w', true);
        Walk(Pg, 'b2', false);
        Observer.Finish(Expected);
    end;

    [Test]
    procedure PN_OW_1()
    begin
        OW(1, 'open=~rd=OLD@1 | ~w log=~w val=~w end=0 | ~b log=~b val=~b end=0 | ~');
    end;

    [Test]
    procedure PN_LA_1()
    begin
        LA(1, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=~w val=~w end=0 | ~');
    end;

    [Test]
    procedure PN_OW_19()
    begin
        OW(19, 'open=~rd=OLD@1 | ~w log=[2..19] ~w val=[2..19]OLD ~w end=18 | ~b log=[18..1] ~b val=[18..1]OLD ~b end=18 | ~');
    end;

    [Test]
    procedure PN_LA_19()
    begin
        LA(19, 'open=~rd=OLD@1 | ~stand=OLD@19 | ~b log=[18..1] ~b val=[18..1]OLD ~b end=18 | ~w log=[2..19] ~w val=[2..19]OLD ~w end=18 | ~');
    end;

    [Test]
    procedure PN_ST_f_19()
    begin
        ST(19, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..19] ~w val=[2..19]OLD ~w end=18 | ~b2 log=[18..1] ~b2 val=[18..1]OLD ~b2 end=18 | ~');
    end;

    [Test]
    procedure PN_ST_last_19()
    begin
        ST(19, true, 'open=~rd=OLD@1 | ~stand=OLD@19 | ~b log=[18..1] ~b val=[18..1]OLD ~b end=18 | ~w log=[2..19] ~w val=[2..19]OLD ~w end=18 | ~b2 log=[18..1] ~b2 val=[18..1]OLD ~b2 end=18 | ~');
    end;

    [Test]
    procedure PN_OW_20()
    begin
        OW(20, 'open=~rd=OLD@1 | ~w log=[2..20] ~w val=[2..20]OLD ~w end=19 | ~b log=[19..1] ~b val=[19..1]OLD ~b end=19 | ~');
    end;

    [Test]
    procedure PN_LA_20()
    begin
        LA(20, 'open=~rd=OLD@1 | ~stand=OLD@20 | ~b log=[19..1] ~b val=[19..1]OLD ~b end=19 | ~w log=[2..20] ~w val=[2..20]OLD ~w end=19 | ~');
    end;

    [Test]
    procedure PN_ST_f_20()
    begin
        ST(20, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..20] ~w val=[2..20]OLD ~w end=19 | ~b2 log=[19..1] ~b2 val=[19..1]OLD ~b2 end=19 | ~');
    end;

    [Test]
    procedure PN_ST_last_20()
    begin
        ST(20, true, 'open=~rd=OLD@1 | ~stand=OLD@20 | ~b log=[19..1] ~b val=[19..1]OLD ~b end=19 | ~w log=[2..20] ~w val=[2..20]OLD ~w end=19 | ~b2 log=[19..1] ~b2 val=[19..1]OLD ~b2 end=19 | ~');
    end;

    [Test]
    procedure PN_OW_21()
    begin
        OW(21, 'open=~rd=OLD@1 | ~w log=[2..21] ~w val=[2..21]OLD ~w end=20 | ~b log=[20..1] ~b val=[20..1]OLD ~b end=20 | ~');
    end;

    [Test]
    procedure PN_LA_21()
    begin
        LA(21, 'open=~rd=OLD@1 | ~stand=OLD@21 | ~b log=[20..1] ~b val=[20..1]OLD ~b end=20 | ~w log=[2..21] ~w val=[2..21]OLD ~w end=20 | ~');
    end;

    [Test]
    procedure PN_ST_f_21()
    begin
        ST(21, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..21] ~w val=[2..20]OLD [21]NEW ~w end=20 | ~b2 log=[20..1] ~b2 val=[20..1]OLD ~b2 end=20 | ~');
    end;

    [Test]
    procedure PN_ST_last_21()
    begin
        ST(21, true, 'open=~rd=OLD@1 | ~stand=OLD@21 | ~b log=[20..1] ~b val=[20..1]OLD ~b end=20 | ~w log=[2..21] ~w val=[2..21]OLD ~w end=20 | ~b2 log=[20..1] ~b2 val=[20..1]OLD ~b2 end=20 | ~');
    end;

    [Test]
    procedure PN_OW_39()
    begin
        OW(39, 'open=~rd=OLD@1 | ~w log=[2..39] ~w val=[2..39]OLD ~w end=38 | ~b log=[38..1] ~b val=[38..1]OLD ~b end=38 | ~');
    end;

    [Test]
    procedure PN_LA_39()
    begin
        LA(39, 'open=~rd=OLD@1 | ~stand=OLD@39 | ~b log=[38..1] ~b val=[38..1]OLD ~b end=38 | ~w log=[2..39] ~w val=[2..39]OLD ~w end=38 | ~');
    end;

    [Test]
    procedure PN_ST_f_39()
    begin
        ST(39, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..39] ~w val=[2..20]OLD [21..39]NEW ~w end=38 | ~b2 log=[38..1] ~b2 val=[38..21]NEW [20..1]OLD ~b2 end=38 | ~');
    end;

    [Test]
    procedure PN_ST_last_39()
    begin
        ST(39, true, 'open=~rd=OLD@1 | ~stand=OLD@39 | ~b log=[38..1] ~b val=[38..1]OLD ~b end=38 | ~w log=[2..39] ~w val=[2..39]OLD ~w end=38 | ~b2 log=[38..1] ~b2 val=[38..1]OLD ~b2 end=38 | ~');
    end;

    [Test]
    procedure PN_OW_40()
    begin
        OW(40, 'open=~rd=OLD@1 | ~w log=[2..40] ~w val=[2..40]OLD ~w end=39 | ~b log=[39..1] ~b val=[39..1]OLD ~b end=39 | ~');
    end;

    [Test]
    procedure PN_LA_40()
    begin
        LA(40, 'open=~rd=OLD@1 | ~stand=OLD@40 | ~b log=[39..1] ~b val=[39..1]OLD ~b end=39 | ~w log=[2..40] ~w val=[2..40]OLD ~w end=39 | ~');
    end;

    [Test]
    procedure PN_ST_f_40()
    begin
        ST(40, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..40] ~w val=[2..20]OLD [21..40]NEW ~w end=39 | ~b2 log=[39..1] ~b2 val=[39..21]NEW [20..1]OLD ~b2 end=39 | ~');
    end;

    [Test]
    procedure PN_ST_last_40()
    begin
        ST(40, true, 'open=~rd=OLD@1 | ~stand=OLD@40 | ~b log=[39..1] ~b val=[39..1]OLD ~b end=39 | ~w log=[2..40] ~w val=[2..40]OLD ~w end=39 | ~b2 log=[39..1] ~b2 val=[39..1]OLD ~b2 end=39 | ~');
    end;

    [Test]
    procedure PN_OW_41()
    begin
        OW(41, 'open=~rd=OLD@1 | ~w log=[2..41] ~w val=[2..41]OLD ~w end=40 | ~b log=[40..1] ~b val=[40..1]OLD ~b end=40 | ~');
    end;

    [Test]
    procedure PN_LA_41()
    begin
        LA(41, 'open=~rd=OLD@1 | ~stand=OLD@41 | ~b log=[40..1] ~b val=[40..1]OLD ~b end=40 | ~w log=[2..41] ~w val=[2..41]OLD ~w end=40 | ~');
    end;

    [Test]
    procedure PN_ST_f_41()
    begin
        ST(41, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..41] ~w val=[2..20]OLD [21..41]NEW ~w end=40 | ~b2 log=[40..1] ~b2 val=[40..21]NEW [20..1]OLD ~b2 end=40 | ~');
    end;

    [Test]
    procedure PN_ST_last_41()
    begin
        ST(41, true, 'open=~rd=OLD@1 | ~stand=OLD@41 | ~b log=[40..1] ~b val=[40..1]OLD ~b end=40 | ~w log=[2..41] ~w val=[2..41]OLD ~w end=40 | ~b2 log=[40..1] ~b2 val=[40..1]OLD ~b2 end=40 | ~');
    end;

    [Test]
    procedure PN_OW_60()
    begin
        OW(60, 'open=~rd=OLD@1 | ~w log=[2..60] ~w val=[2..60]OLD ~w end=59 | ~b log=[59..1] ~b val=[59..1]OLD ~b end=59 | ~');
    end;

    [Test]
    procedure PN_LA_60()
    begin
        LA(60, 'open=~rd=OLD@1 | ~stand=OLD@60 | ~b log=[59..1] ~b val=[59..1]OLD ~b end=59 | ~w log=[2..60] ~w val=[2..60]OLD ~w end=59 | ~');
    end;

    [Test]
    procedure PN_ST_f_60()
    begin
        ST(60, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..60] ~w val=[2..20]OLD [21..60]NEW ~w end=59 | ~b2 log=[59..1] ~b2 val=[59..21]NEW [20..1]OLD ~b2 end=59 | ~');
    end;

    [Test]
    procedure PN_ST_last_60()
    begin
        ST(60, true, 'open=~rd=OLD@1 | ~stand=OLD@60 | ~b log=[59..1] ~b val=[59..1]OLD ~b end=59 | ~w log=[2..60] ~w val=[2..60]OLD ~w end=59 | ~b2 log=[59..1] ~b2 val=[59..1]OLD ~b2 end=59 | ~');
    end;

    [Test]
    procedure PN_OW_100()
    begin
        OW(100, 'open=~rd=OLD@1 | ~w log=[2..100] ~w val=[2..100]OLD ~w end=99 | ~b log=[99..1] ~b val=[99..1]OLD ~b end=99 | ~');
    end;

    [Test]
    procedure PN_LA_100()
    begin
        LA(100, 'open=~rd=OLD@1 | ~stand=OLD@100 | ~b log=[99..1] ~b val=[99..1]OLD ~b end=99 | ~w log=[2..100] ~w val=[2..100]OLD ~w end=99 | ~');
    end;

    [Test]
    procedure PN_ST_f_100()
    begin
        ST(100, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..100] ~w val=[2..20]OLD [21..100]NEW ~w end=99 | ~b2 log=[99..1] ~b2 val=[99..21]NEW [20..1]OLD ~b2 end=99 | ~');
    end;

    [Test]
    procedure PN_ST_last_100()
    begin
        ST(100, true, 'open=~rd=OLD@1 | ~stand=OLD@100 | ~b log=[99..1] ~b val=[99..1]OLD ~b end=99 | ~w log=[2..100] ~w val=[2..100]OLD ~w end=99 | ~b2 log=[99..1] ~b2 val=[99..1]OLD ~b2 end=99 | ~');
    end;

    [Test]
    procedure PN_OW_200()
    begin
        OW(200, 'open=~rd=OLD@1 | ~w log=[2..200] ~w val=[2..200]OLD ~w end=199 | ~b log=[199..1] ~b val=[199..1]OLD ~b end=199 | ~');
    end;

    [Test]
    procedure PN_LA_200()
    begin
        LA(200, 'open=~rd=OLD@1 | ~stand=OLD@200 | ~b log=[199..1] ~b val=[199..1]OLD ~b end=199 | ~w log=[2..200] ~w val=[2..200]OLD ~w end=199 | ~');
    end;

    [Test]
    procedure PN_ST_f_200()
    begin
        ST(200, false, 'open=~rd=OLD@1 | ~stand=OLD@1 | ~b log=~b val=~b end=0 | ~w log=[2..200] ~w val=[2..20]OLD [21..200]NEW ~w end=199 | ~b2 log=[199..1] ~b2 val=[199..21]NEW [20..1]OLD ~b2 end=199 | ~');
    end;

    [Test]
    procedure PN_ST_last_200()
    begin
        ST(200, true, 'open=~rd=OLD@1 | ~stand=OLD@200 | ~b log=[199..1] ~b val=[199..1]OLD ~b end=199 | ~w log=[2..200] ~w val=[2..200]OLD ~w end=199 | ~b2 log=[199..1] ~b2 val=[199..1]OLD ~b2 end=199 | ~');
    end;
}
