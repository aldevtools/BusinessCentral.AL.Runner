// Shapes of Validate on a Sum FlowField next to what corpus PRs 2715 and 2687 measure. A test fails with
// 'unexpected result' when the runner answers and the answer is not the expected one.
table 50100 "NVS Src"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Parent No."; Integer) { }
        field(3; Amount; Decimal) { }
        field(4; Kind; Code[10]) { }
        field(5; Qty; Integer) { }
        field(6; Flag; Boolean) { InitValue = true; }
        field(7; "Posting Date"; Date) { }
        field(8; Opt; Option) { OptionMembers = One,Two,Three; }
    }
    keys { key(PK; "Entry No.") { } }
}

table 50106 "NVS Text Src"
{
    fields
    {
        field(1; "Entry Text"; Text[20]) { }
        field(2; "Parent No."; Integer) { }
        field(3; Amount; Decimal) { }
    }
    keys { key(PK; "Entry Text") { } }
}

table 50107 "NVS Setup"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Code[10]) { }
    }
    keys { key(PK; "No.") { } }
}

table 50101 "NVS Plain Src"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Parent No."; Integer) { }
        field(3; Amount; Decimal) { }
    }
    keys { key(PK; "Entry No.") { } }
}

table 50102 "NVS Code Src"
{
    fields
    {
        field(1; "Entry Code"; Code[10]) { }
        field(2; "Parent No."; Integer) { }
        field(3; Amount; Decimal) { }
    }
    keys { key(PK; "Entry Code") { } }
}

table 50103 "NVS Date Src"
{
    fields
    {
        field(1; "Entry Date"; Date) { }
        field(2; "Parent No."; Integer) { }
        field(3; Amount; Decimal) { }
    }
    keys { key(PK; "Entry Date") { } }
}

table 50105 "NVS Two Key Src"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Positive; Boolean) { }
        field(3; "Parent No."; Integer) { }
        field(4; "Source Type"; Integer) { }
        field(5; Amount; Decimal) { }
    }
    keys { key(PK; "Entry No.", Positive) { } }
}

table 50104 "NVS Parent"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; "Kind Filter"; Code[10]) { FieldClass = FlowFilter; }
        field(10; Plain; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Plain Src".Amount where("Parent No." = field("No.")));
        }
        field(11; Negated; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = - sum("NVS Plain Src".Amount where("Parent No." = field("No.")));
        }
        field(12; CodeKey; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Code Src".Amount where("Parent No." = field("No.")));
        }
        field(13; DateKey; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Date Src".Amount where("Parent No." = field("No.")));
        }
        field(14; ByConst; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Amount where("Parent No." = field("No."), Kind = const('X')));
        }
        field(15; ByConstQty; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Amount where("Parent No." = field("No."), Qty = const(7)));
        }
        field(16; ByFilter; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Amount where("Parent No." = field("No."), Kind = filter('B' .. 'D')));
        }
        field(17; ByNot; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Amount where("Parent No." = field("No."), Kind = filter(<> 'X')));
        }
        field(18; ByFlow; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Amount where("Parent No." = field("No."), Kind = field("Kind Filter")));
        }
        field(19; TwoConds; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Amount where("Parent No." = field("No."), Kind = const('X'), Kind = filter('X' .. 'Y')));
        }
        field(20; WholeSum; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Qty where("Parent No." = field("No.")));
        }
        field(21; HookedWholeSum; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Qty where("Parent No." = field("No.")));
            trigger OnValidate()
            begin
            end;
        }
        field(22; TwoKeyConst; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Two Key Src".Amount where("Parent No." = field("No."), "Source Type" = const(37)));
        }
        field(3; "Date Filter"; Date) { FieldClass = FlowFilter; }
        field(4; "Kind Text"; Code[20]) { }
        field(23; "Parent Kind"; Code[10])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("NVS Setup".Kind where("No." = field("No.")));
        }
        field(24; ByParentKind; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Amount where("Parent No." = field("No."), Kind = field("Parent Kind")));
        }
        field(25; ByUpper; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Amount where("Parent No." = field("No."), "Posting Date" = field(upperlimit("Date Filter"))));
        }
        field(26; ByFieldFilter; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Amount where("Parent No." = field("No."), Kind = field(filter("Kind Text"))));
        }
        field(27; ByConstOpt; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Amount where("Parent No." = field("No."), Opt = const(Two)));
        }
        field(28; TextKey; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Text Src".Amount where("Parent No." = field("No.")));
        }
        field(29; LinkAndFilter; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Amount where("Parent No." = field("No."), Kind = field("Kind Text 10"), Kind = field(filter("Kind Text"))));
        }
        field(5; "Kind Text 10"; Code[10]) { }
        field(6; "Qty Filter"; Integer) { FieldClass = FlowFilter; }
        field(30; ByUpperQty; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NVS Src".Amount where("Parent No." = field("No."), Qty = field(upperlimit("Qty Filter"))));
        }
    }
    keys { key(PK; "No.") { } }
}

codeunit 50100 "NVS Tests"
{
    Subtype = Test;

    [Test]
    procedure PlainRowPresent()
    var
        P: Record "NVS Parent";
        S: Record "NVS Plain Src";
    begin
        Clean();
        AddPlain();
        P."No." := 1;
        P.Validate(Plain, 25);
        S.FindLast();
        Check((S."Entry No." = 2) and (S.Amount = 15));
    end;

    [Test]
    procedure PlainEmptySource()
    var
        P: Record "NVS Parent";
        S: Record "NVS Plain Src";
    begin
        Clean();
        P."No." := 1;
        P.Validate(Plain, 25);
        S.FindLast();
        Check(S."Entry No." = 1);
    end;

    [Test]
    procedure NegatedBothNotZero()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        AddPlain();
        P."No." := 1;
        P.CalcFields(Negated);
        P.Validate(Negated, 5);
        P.CalcFields(Negated);
        Check(P.Negated = 5);
    end;

    [Test]
    procedure TemporaryParent()
    var
        TempP: Record "NVS Parent" temporary;
        S: Record "NVS Plain Src";
    begin
        Clean();
        AddPlain();
        TempP."No." := 1;
        TempP.Validate(Plain, 25);
        Check((S.Count() = 1) and (TempP.Plain = 25));
    end;

    [Test]
    procedure CodeKeySource()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        asserterror P.Validate(CodeKey, 25);
        Check((GetLastErrorCode() = 'FlowFieldValidation') and (P.CodeKey = 0));
    end;

    [Test]
    procedure CodeKeySourceSameValue()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        P.Validate(CodeKey, 0);
    end;

    [Test]
    procedure DateKeySource()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        asserterror P.Validate(DateKey, 25);
        Check(GetLastErrorCode() = 'FlowFieldValidation');
    end;

    [Test]
    procedure ConstCondition()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        P."No." := 1;
        P.Validate(ByConst, 25);
        S.FindLast();
        Check((S.Kind = 'X') and S.Flag);
    end;

    [Test]
    procedure ConstOnInteger()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        P."No." := 1;
        P.Validate(ByConstQty, 25);
        S.FindLast();
        Check(S.Qty = 7);
    end;

    [Test]
    procedure ConstOnOption()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        P."No." := 1;
        P.Validate(ByConstOpt, 25);
        S.FindLast();
        Check(S.Opt = S.Opt::Two);
    end;

    [Test]
    procedure ParentFlowFieldCondition()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
        Setup: Record "NVS Setup";
    begin
        Clean();
        Setup."No." := 1;
        Setup.Kind := 'PK';
        Setup.Insert();
        P."No." := 1;
        P.Validate(ByParentKind, 25);
        S.FindLast();
        Check(S.Kind = 'PK');
    end;

    [Test]
    procedure ParentFlowFieldSameValue()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        P."No." := 1;
        P.Validate(ByParentKind, 0);
        Check(S.IsEmpty());
    end;

    [Test]
    procedure UpperLimitOfRange()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        P."No." := 1;
        P.SetRange("Date Filter", DMY2Date(1, 1, 2026), DMY2Date(31, 1, 2026));
        P.Validate(ByUpper, 25);
        S.FindLast();
        Check(S."Posting Date" = DMY2Date(31, 1, 2026));
    end;

    [Test]
    procedure UpperLimitUnset()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        P."No." := 1;
        P.Validate(ByUpper, 25);
        S.FindLast();
        Check(S."Posting Date" = 0D);
    end;

    [Test]
    procedure FieldFilterAlternatives()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        P."No." := 1;
        P."Kind Text" := 'B|A';
        P.Validate(ByFieldFilter, 25);
        S.FindLast();
        Check(S.Kind = 'A');
    end;

    [Test]
    procedure TextKeySource()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        asserterror P.Validate(TextKey, 25);
        Check(GetLastErrorCode() = 'FlowFieldValidation');
    end;

    [Test]
    procedure NegatedUnchangedSum()
    var
        P: Record "NVS Parent";
        S: Record "NVS Plain Src";
    begin
        Clean();
        AddPlain();
        P."No." := 1;
        P.CalcFields(Negated);
        P.Validate(Negated);
        Check((S.Count() = 1) and (P.Negated = -10));
    end;

    [Test]
    procedure FlowFilterNotEqualSameValue()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        P."No." := 1;
        P.SetFilter("Kind Filter", '<>A');
        P.Validate(ByFlow, 0);
        Check(S.IsEmpty());
    end;

    [Test]
    procedure TwoFilterGroupsStayRefused()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        SetTwoGroups(P);
        P.Validate(ByFlow, 25);
    end;

    [Test]
    procedure TwoFilterGroupsSameValueStaysRefused()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        SetTwoGroups(P);
        P.Validate(ByFlow, 0);
    end;

    [Test]
    procedure FilterRange()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        P."No." := 1;
        P.Validate(ByFilter, 25);
        S.FindLast();
        Check(S.Kind = 'B');
    end;

    [Test]
    procedure FilterNotEqualError()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        asserterror P.Validate(ByNot, 25);
        Check(GetLastErrorCode() = 'DB:Ok');
    end;

    [Test]
    procedure FlowFilterOneValue()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        AddSrc();
        P."No." := 1;
        P.SetRange("Kind Filter", 'K');
        P.Validate(ByFlow, 25);
        S.FindLast();
        Check(S.Kind = 'K');
    end;

    [Test]
    procedure FlowFilterAlternatives()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        P."No." := 1;
        P.SetFilter("Kind Filter", 'B|A');
        P.Validate(ByFlow, 25);
        S.FindLast();
        Check(S.Kind = 'A');
    end;

    [Test]
    procedure FlowFilterTwoNotEqualError()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        P.SetFilter("Kind Filter", '<>A&<>B');
        asserterror P.Validate(ByFlow, 25);
        Check(GetLastErrorCode() = 'DB:Ok');
    end;

    [Test]
    procedure TwoConditionsOneFieldStaysRefused()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        P.Validate(TwoConds, 25);
    end;

    [Test]
    procedure TwoConditionsOneFieldSameValueStaysRefused()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        P.Validate(TwoConds, 0);
    end;

    // field() and field(filter()) on one field are the two conditions that lower.
    [Test]
    procedure LinkAndFieldFilterSameValue()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        P."No." := 1;
        P.Validate(LinkAndFilter, 0);
        Check(S.IsEmpty() and (P.LinkAndFilter = 0));
    end;

    [Test]
    procedure LinkAndFieldFilterStaysRefused()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        P.Validate(LinkAndFilter, 25);
    end;

    [Test]
    procedure UpperLimitOpenStart()
    var
        P: Record "NVS Parent";
        S: Record "NVS Src";
    begin
        Clean();
        P."No." := 1;
        P.SetFilter("Date Filter", '..%1', DMY2Date(31, 1, 2026));
        P.Validate(ByUpper, 25);
        S.FindLast();
        Check(S."Posting Date" = DMY2Date(31, 1, 2026));
    end;

    [Test]
    procedure UpperLimitNoUpperBound()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        P.SetFilter("Date Filter", '>%1', DMY2Date(31, 1, 2026));
        asserterror P.Validate(ByUpper, 0);
        Check(GetLastErrorCode() = 'DB:NotIntervalFilter');
    end;

    [Test]
    procedure UpperLimitIntegerNoUpperBound()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        P.SetFilter("Qty Filter", '>%1', 5);
        asserterror P.Validate(ByUpperQty, 0);
    end;

    [Test]
    procedure WholeNumberSum()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        asserterror P.Validate(WholeSum, 25);
        Check(GetLastErrorCode() = 'FlowFieldValidation');
    end;

    [Test]
    procedure HookedWholeNumberSumStaysRefused()
    var
        P: Record "NVS Parent";
    begin
        Clean();
        P."No." := 1;
        P.Validate(HookedWholeSum, 25);
    end;

    [Test]
    procedure TwoFieldKeyConstSameValue()
    var
        P: Record "NVS Parent";
        S: Record "NVS Two Key Src";
    begin
        S.DeleteAll();
        P."No." := 1;
        P.Validate(TwoKeyConst, 0);
        Check(S.IsEmpty() and (P.TwoKeyConst = 0));
    end;

    local procedure Clean()
    var
        S: Record "NVS Src";
        Plain: Record "NVS Plain Src";
        Setup: Record "NVS Setup";
    begin
        S.DeleteAll();
        Plain.DeleteAll();
        Setup.DeleteAll();
    end;

    local procedure SetTwoGroups(var P: Record "NVS Parent")
    begin
        P.SetFilter("Kind Filter", 'A|B');
        P.FilterGroup(2);
        P.SetFilter("Kind Filter", 'B|C');
        P.FilterGroup(0);
    end;

    local procedure AddPlain()
    var
        S: Record "NVS Plain Src";
    begin
        S."Entry No." := 1;
        S."Parent No." := 1;
        S.Amount := 10;
        S.Insert();
    end;

    local procedure AddSrc()
    var
        S: Record "NVS Src";
    begin
        S."Entry No." := 1;
        S."Parent No." := 1;
        S.Insert();
    end;

    local procedure Check(Ok: Boolean)
    begin
        if not Ok then
            Error('unexpected result');
    end;
}
