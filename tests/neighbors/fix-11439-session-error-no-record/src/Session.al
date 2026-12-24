// Issue 11439: a session StartSession started without a record that ends with an AL Error. A separate app because
// StartSession is served only under TestIsolation Disabled (flags.txt).
table 78650 "SE Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 78651 "SE Literal"
{
    trigger OnRun()
    begin
        Keep();
        Error('plain x');
    end;

    local procedure Keep()
    var
        Row: Record "SE Row";
    begin
        Row."Code" := 'KEPT';
        Row.Insert();
        Commit();
        Row."Code" := 'GONE';
        Row.Insert();
    end;
}

codeunit 78652 "SE Literal Arg"
{
    trigger OnRun()
    begin
        Keep();
        Error('plain %1', 'x');
    end;

    local procedure Keep()
    var
        Row: Record "SE Row";
    begin
        Row."Code" := 'KEPT';
        Row.Insert();
        Commit();
        Row."Code" := 'GONE';
        Row.Insert();
    end;
}

codeunit 78653 "SE Label"
{
    trigger OnRun()
    var
        Lbl: Label 'plain x';
    begin
        Keep();
        Error(Lbl);
    end;

    local procedure Keep()
    var
        Row: Record "SE Row";
    begin
        Row."Code" := 'KEPT';
        Row.Insert();
        Commit();
        Row."Code" := 'GONE';
        Row.Insert();
    end;
}

codeunit 78654 "SE Text Var"
{
    trigger OnRun()
    var
        Txt: Text;
    begin
        Keep();
        begin
            Txt := 'plain x';
            Error(Txt);
        end;
    end;

    local procedure Keep()
    var
        Row: Record "SE Row";
    begin
        Row."Code" := 'KEPT';
        Row.Insert();
        Commit();
        Row."Code" := 'GONE';
        Row.Insert();
    end;
}

codeunit 78655 "SE StrSubstNo"
{
    trigger OnRun()
    begin
        Keep();
        Error(StrSubstNo('plain %1', 'x'));
    end;

    local procedure Keep()
    var
        Row: Record "SE Row";
    begin
        Row."Code" := 'KEPT';
        Row.Insert();
        Commit();
        Row."Code" := 'GONE';
        Row.Insert();
    end;
}

codeunit 78656 "SE Empty"
{
    trigger OnRun()
    begin
        Keep();
        Error('');
    end;

    local procedure Keep()
    var
        Row: Record "SE Row";
    begin
        Row."Code" := 'KEPT';
        Row.Insert();
        Commit();
        Row."Code" := 'GONE';
        Row.Insert();
    end;
}

codeunit 78657 "SE Get"
{
    trigger OnRun()
    var
        Missing: Record "SE Row";
    begin
        Keep();
        Missing.Get('NONE');
    end;

    local procedure Keep()
    var
        Row: Record "SE Row";
    begin
        Row."Code" := 'KEPT';
        Row.Insert();
        Commit();
        Row."Code" := 'GONE';
        Row.Insert();
    end;
}

codeunit 78658 "SE Divide"
{
    trigger OnRun()
    var
        Zero: Integer;
    begin
        Keep();
        Zero := 1 div Zero;
    end;

    local procedure Keep()
    var
        Row: Record "SE Row";
    begin
        Row."Code" := 'KEPT';
        Row.Insert();
        Commit();
        Row."Code" := 'GONE';
        Row.Insert();
    end;
}

codeunit 78659 "SE Number"
{
    trigger OnRun()
    var
        Row: Record "SE Row";
    begin
        Row."Code" := 'GONE';
        Row.Insert();
        NumberSequence.Next('SE-SEQ');
        Error('plain x');
    end;
}

codeunit 78660 "SE Session Tests"
{
    Subtype = Test;

    local procedure Start(CodeunitId: Integer; Name: Text)
    var
        Row: Record "SE Row";
        SessionId: Integer;
    begin
        Row.DeleteAll();
        Commit();
        if not Session.StartSession(SessionId, CodeunitId) then
            Error('%1: not started', Name);
        Expect();
    end;

    local procedure Expect()
    var
        Row: Record "SE Row";
    begin
        if not Row.Get('KEPT') then
            Error('the committed row is gone');
        if Row.Get('GONE') then
            Error('the uncommitted row stays');
    end;

    [Test]
    procedure Record_LiteralArg()
    var
        SessionId: Integer;
        Row: Record "SE Row";
    begin
        Row.DeleteAll();
        Commit();
        Session.StartSession(SessionId, Codeunit::"SE Literal Arg", CompanyName(), Row);
        Expect();
    end;

    [Test]
    procedure NoRecord_Literal()
    begin
        Start(Codeunit::"SE Literal", 'Literal');
    end;

    [Test]
    procedure NoRecord_NumberStaysTaken()
    var
        SessionId: Integer;
        First: BigInteger;
    begin
        if NumberSequence.Exists('SE-SEQ') then
            NumberSequence.Delete('SE-SEQ');
        NumberSequence.Insert('SE-SEQ', 1, 1);
        Commit();
        Session.StartSession(SessionId, Codeunit::"SE Number");
        First := NumberSequence.Next('SE-SEQ');
        if First <> 2 then
            Error('next is %1', First);
    end;

    [Test]
    procedure Company_Literal()
    var
        SessionId: Integer;
        Row: Record "SE Row";
    begin
        Row.DeleteAll();
        Commit();
        Session.StartSession(SessionId, Codeunit::"SE Literal", CompanyName());
        Expect();
    end;

    [Test]
    procedure NoRecord_LiteralArg()
    begin
        Start(Codeunit::"SE Literal Arg", 'LiteralArg');
    end;

    [Test]
    procedure NoRecord_Label()
    begin
        Start(Codeunit::"SE Label", 'Label');
    end;

    [Test]
    procedure NoRecord_TextVar()
    begin
        Start(Codeunit::"SE Text Var", 'TextVar');
    end;

    [Test]
    procedure NoRecord_StrSubstNo()
    begin
        Start(Codeunit::"SE StrSubstNo", 'StrSubstNo');
    end;

    [Test]
    procedure NoRecord_Empty()
    begin
        Start(Codeunit::"SE Empty", 'Empty');
    end;

    [Test]
    procedure NoRecord_Get()
    begin
        Start(Codeunit::"SE Get", 'Get');
    end;

    [Test]
    procedure NoRecord_Divide()
    begin
        Start(Codeunit::"SE Divide", 'Divide');
    end;
}
