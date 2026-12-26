// Shapes next to the mixed TableRelation of corpus:"Test TableExt Field Relation" (PYD_ModifyTableRelation_ cells): a table and its
// extensions set relations with and without a condition on one field. CondPlain, CondPlainPlain, ElseCond and PlainElse are the
// measured mixes. Every other field differs from one of them in one fact and stays refused.
table 79500 "MRA A"
{
    LookupPageId = "MRA A List";
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Flag; Boolean) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

table 79501 "MRA B"
{
    LookupPageId = "MRA B List";
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Flag; Boolean) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

table 79502 "MRA Int A"
{
    
    fields
    {
        field(1; Code; Integer) { }
        field(2; Flag; Boolean) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

table 79503 "MRA Int B"
{
    
    fields
    {
        field(1; Code; Integer) { }
        field(2; Flag; Boolean) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

enum 79504 "MRA Kind" { Extensible = false; value(0; X) { } value(1; Y) { } value(2; Z) { } }

table 79505 "MRA Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = X,Y,Z; }
        field(3; EnumKind; Enum "MRA Kind") { }
        field(4; Num; Integer) { }
        field(10; CondPlain; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A"; }
        field(11; CondPlainPlain; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A"; }
        field(12; ElseCond; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A" else "MRA B"; }
        field(13; PlainElse; Code[20]) { TableRelation = "MRA A"; }
        field(14; ElseIfPlain; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A" else if (Kind = const(Y)) "MRA B"; }
        field(20; PlainCond; Code[20]) { TableRelation = "MRA A"; }
        field(21; CondWhere; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A"; }
        field(22; CondNamed; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A"; }
        field(23; CondFilter; Code[20]) { TableRelation = if (Kind = filter(X)) "MRA A"; }
        field(24; CondEnum; Code[20]) { TableRelation = if (EnumKind = const(X)) "MRA A"; }
        field(25; CondTwo; Code[20]) { TableRelation = if (Kind = const(X), Num = const(0)) "MRA A"; }
        field(26; CondInteger; Integer) { TableRelation = if (Kind = const(X)) "MRA Int A"; }
        field(27; CondText; Text[20]) { TableRelation = if (Kind = const(X)) "MRA A"; }
        field(28; CondElse; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A"; }
        field(29; NoOwn; Code[20]) { }
        field(30; CondCondPlain; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A"; }
        field(31; CondOtherApp; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A"; }
        field(32; CondFlowFilter; Code[20]) { FieldClass = FlowFilter; TableRelation = if (Kind = const(X)) "MRA A"; }
        field(33; CondCond; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A"; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 79506 "MRA Line One" extends "MRA Line"
{
    fields
    {
        modify(CondPlain) { TableRelation = "MRA B"; }
        modify(CondPlainPlain) { TableRelation = "MRA B"; }
        modify(ElseCond) { TableRelation = if (Kind = const(Z)) "MRA A"; }
        modify(PlainElse) { TableRelation = if (Kind = const(Y)) "MRA B" else "MRA B"; }
        modify(ElseIfPlain) { TableRelation = "MRA A"; }
        modify(PlainCond) { TableRelation = if (Kind = const(Y)) "MRA B"; }
        modify(CondWhere) { TableRelation = "MRA B" where(Flag = const(false)); }
        modify(CondNamed) { TableRelation = "MRA B".Code; }
        modify(CondFilter) { TableRelation = "MRA B"; }
        modify(CondEnum) { TableRelation = "MRA B"; }
        modify(CondTwo) { TableRelation = "MRA B"; }
        modify(CondInteger) { TableRelation = "MRA Int B"; }
        modify(CondText) { TableRelation = "MRA B"; }
        modify(CondElse) { TableRelation = if (Kind = const(Y)) "MRA B" else "MRA A"; }
        modify(NoOwn) { TableRelation = if (Kind = const(X)) "MRA A"; }
        modify(CondCondPlain) { TableRelation = if (Kind = const(Y)) "MRA B"; }
        modify(CondOtherApp) { TableRelation = "MRA Other B"; }
        modify(CondFlowFilter) { TableRelation = "MRA B"; }
        modify(CondCond) { TableRelation = if (Kind = const(Y)) "MRA B"; }
    }
}

tableextension 79507 "MRA Line Two" extends "MRA Line"
{
    fields
    {
        modify(CondPlainPlain) { TableRelation = "MRA A"; }
        modify(NoOwn) { TableRelation = "MRA B"; }
        modify(CondCondPlain) { TableRelation = "MRA A"; }
    }
}

table 79508 "MRA Reversed"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = X,Y,Z; }
        field(3; Ref; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A"; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// Two extensions whose order in the file is not the order of their ids.
tableextension 79510 "MRA Reversed One" extends "MRA Reversed" { fields { modify(Ref) { TableRelation = "MRA B"; } } }
tableextension 79509 "MRA Reversed Two" extends "MRA Reversed" { fields { modify(Ref) { TableRelation = "MRA A"; } } }

table 79519 "MRA Rename"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = X,Y,"MRA Word"; }
        field(3; Ref; Code[20]) { TableRelation = if (Kind = const("MRA Word")) "MRA A"; }
        field(4; Free; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A"; ValidateTableRelation = false; }
        field(5; Short; Code[5]) { TableRelation = if (Kind = const(X)) "MRA A"; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 79549 "MRA Rename Ext" extends "MRA Rename" { fields { modify(Ref) { TableRelation = "MRA B"; } modify(Free) { TableRelation = "MRA B"; } modify(Short) { TableRelation = "MRA B"; } } }

table 79554 "MRA Parent"
{
    fields { field(1; Code; Code[20]) { } field(2; Blocked; Boolean) { } field(3; Item; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 79555 "MRA Keyed"
{
    fields { field(1; Grp; Code[20]) { } field(2; Code; Code[20]) { } }
    keys { key(PK; Grp, Code) { Clustered = true; } }
}

table 79556 "MRA Paint"
{
    fields { field(1; Id; Code[20]) { } field(2; "MRA Color"; Code[20]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 79557 "MRA Color"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

// One field per way in which the arm of an earlier text applies to a row or not. The last text names another table.
table 79558 "MRA Arm"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = X,Y,Z; }
        field(3; Item; Code[20]) { }
        field(10; Cond; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A"; }
        field(11; Middle; Code[20]) { TableRelation = if (Kind = const(X)) "MRA A"; }
        field(12; ElseArm; Code[20]) { TableRelation = if (Kind = const(X)) "MRA Word" else "MRA B"; }
        field(13; Blocked; Code[20]) { TableRelation = if (Kind = const(X)) "MRA Parent" where(Blocked = const(false)); }
        field(14; Linked; Code[20]) { TableRelation = if (Kind = const(X)) "MRA Parent" where(Item = field(Item)); }
        field(15; Keyed; Code[20]) { TableRelation = if (Kind = const(X)) "MRA Keyed".Code; }
        field(16; Named; Code[20]) { TableRelation = if (Kind = const(X)) "MRA Paint"."MRA Color"; }
        field(17; Filtered; Code[20]) { TableRelation = if (Kind = filter(X | Y)) "MRA A"; }
        field(18; NoOwn; Code[20]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 79559 "MRA Arm One" extends "MRA Arm"
{
    fields
    {
        modify(Cond) { TableRelation = "MRA Word"; }
        modify(Middle) { TableRelation = "MRA B"; }
        modify(ElseArm) { TableRelation = if (Kind = const(Z)) "MRA Word"; }
        modify(Blocked) { TableRelation = "MRA Word"; }
        modify(Linked) { TableRelation = "MRA Word"; }
        modify(Keyed) { TableRelation = "MRA Word"; }
        modify(Named) { TableRelation = "MRA Word"; }
        modify(Filtered) { TableRelation = "MRA Word"; }
        modify(NoOwn) { TableRelation = if (Kind = const(X)) "MRA A"; }
    }
}

tableextension 79560 "MRA Arm Two" extends "MRA Arm"
{
    fields
    {
        modify(Middle) { TableRelation = "MRA Word"; }
        modify(NoOwn) { TableRelation = "MRA Word"; }
    }
}

table 79553 "MRA Word"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 79550 "MRA Rename NoOwn"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = X,Y,Z; }
        field(3; Ref; Code[20]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// The shape of al-runner issue 11752: no relation of the field's own, a condition, then none.
tableextension 79551 "MRA Rename NoOwn One" extends "MRA Rename NoOwn" { fields { modify(Ref) { TableRelation = if (Kind = const(X)) "MRA A"; } } }
tableextension 79552 "MRA Rename NoOwn Two" extends "MRA Rename NoOwn" { fields { modify(Ref) { TableRelation = "MRA B"; } } }

tableextension 79511 "MRA Other Line Ext" extends "MRA Other Line" { fields { modify(Ref) { TableRelation = "MRA Other B"; } } }

page 79512 "MRA A List" { PageType = List; SourceTable = "MRA A"; layout { area(Content) { repeater(R) { field(Code; Rec.Code) { ApplicationArea = All; } } } } }
page 79513 "MRA B List" { PageType = List; SourceTable = "MRA B"; layout { area(Content) { repeater(R) { field(Code; Rec.Code) { ApplicationArea = All; } } } } }
page 79514 "MRA Card" { PageType = Card; SourceTable = "MRA Line"; layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } field(CondPlain; Rec.CondPlain) { ApplicationArea = All; } } } }
page 79515 "MRA List" { PageType = List; SourceTable = "MRA Line"; layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } field(CondPlain; Rec.CondPlain) { ApplicationArea = All; } } } } }

xmlport 79516 "MRA Import"
{
    Direction = Import;
    schema { textelement(Root) { tableelement(Line; "MRA Line") { fieldattribute(Id; Line.Id) { } fieldattribute(Ref; Line.CondPlain) { FieldValidate = Yes; } } } }
}

codeunit 79517 "MRA Data"
{
    procedure Seed()
    var
        A: Record "MRA A"; B: Record "MRA B"; IntA: Record "MRA Int A"; IntB: Record "MRA Int B";
        OtherA: Record "MRA Other A"; OtherB: Record "MRA Other B"; Line: Record "MRA Line"; Reversed: Record "MRA Reversed"; Renamed: Record "MRA Rename"; Arm: Record "MRA Arm"; Parent: Record "MRA Parent"; Keyed: Record "MRA Keyed"; Color: Record "MRA Color"; NoOwn: Record "MRA Rename NoOwn";
    begin
        A.DeleteAll(); B.DeleteAll(); IntA.DeleteAll(); IntB.DeleteAll(); OtherA.DeleteAll(); OtherB.DeleteAll(); Line.DeleteAll(); Reversed.DeleteAll(); Renamed.DeleteAll(); Arm.DeleteAll(); Parent.DeleteAll(); Keyed.DeleteAll(); Color.DeleteAll(); NoOwn.DeleteAll();
        A.Code := 'ONLYA'; A.Insert(); A.Code := 'BOTH'; A.Insert();
        B.Code := 'ONLYB'; B.Insert(); B.Code := 'BOTH'; B.Insert();
        IntA.Code := 1; IntA.Insert(); IntB.Code := 2; IntB.Insert();
        OtherA.Code := 'ONLYA'; OtherA.Insert(); OtherB.Code := 'ONLYB'; OtherB.Insert();
    end;

    procedure IsNotFoundIn(Related: Text)
    begin
        if StrPos(GetLastErrorText(), StrSubstNo('cannot be found in the related table (%1).', Related)) = 0 then
            Error('Expected a missing row of %1, got: %2', Related, GetLastErrorText());
        if GetLastErrorCode() <> 'DB:PrimRecordNotFound' then
            Error('Code %1', GetLastErrorCode());
    end;

    procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;
}

codeunit 79520 "MRA Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondPlain_X()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::X;
        Line.Validate(CondPlain, 'ONLYA');
        asserterror Line.Validate(CondPlain, 'ONLYB');
        Data.IsNotFoundIn('MRA A');
    end;

    [Test]
    procedure CondPlain_Z()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Z;
        Line.Validate(CondPlain, 'ONLYB');
        asserterror Line.Validate(CondPlain, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;

    [Test]
    procedure CondPlainPlain_X()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::X;
        Line.Validate(CondPlainPlain, 'ONLYA');
        asserterror Line.Validate(CondPlainPlain, 'ONLYB');
        Data.IsNotFoundIn('MRA A');
    end;

    [Test]
    procedure CondPlainPlain_Z()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Z;
        Line.Validate(CondPlainPlain, 'ONLYB');
        asserterror Line.Validate(CondPlainPlain, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;

    [Test]
    procedure ElseCond_X()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::X;
        Line.Validate(ElseCond, 'ONLYA');
        asserterror Line.Validate(ElseCond, 'ONLYB');
        Data.IsNotFoundIn('MRA A');
    end;

    [Test]
    procedure ElseCond_Z()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Z;
        Line.Validate(ElseCond, 'ONLYB');
        asserterror Line.Validate(ElseCond, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;

    [Test]
    procedure PlainElse_X()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::X;
        Line.Validate(PlainElse, 'ONLYA');
        asserterror Line.Validate(PlainElse, 'ONLYB');
        Data.IsNotFoundIn('MRA A');
    end;

    [Test]
    procedure PlainElse_Y()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(PlainElse, 'ONLYA');
        asserterror Line.Validate(PlainElse, 'ONLYB');
        Data.IsNotFoundIn('MRA A');
    end;

    [Test]
    procedure CondPlain_FieldRef()
    var
        Line: Record "MRA Line"; Ref: RecordRef;
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Ref.GetTable(Line);
        Ref.Field(10).Validate('ONLYB');
        asserterror Ref.Field(10).Validate('ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;

    [Test]
    procedure CondPlain_VariantValue()
    var
        Line: Record "MRA Line"; V: Variant;
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        V := 'ONLYB';
        Line.Validate(CondPlain, V);
        V := 'ONLYA';
        asserterror Line.Validate(CondPlain, V);
        Data.IsNotFoundIn('MRA B');
    end;

    [Test]
    procedure CondPlain_WithoutValue()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.CondPlain := 'ONLYB';
        Line.Validate(CondPlain);
        Line.CondPlain := 'ONLYA';
        asserterror Line.Validate(CondPlain);
        Data.IsNotFoundIn('MRA B');
    end;

    [Test]
    procedure CondPlain_Blank()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondPlain, '');
        Data.AreEqual('', Line.CondPlain);
    end;

    [Test]
    procedure CondPlain_Temporary()
    var
        Line: Record "MRA Line" temporary;
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondPlain, 'ONLYB');
        asserterror Line.Validate(CondPlain, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;

    [Test]
    procedure ElseIfPlain_X()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::X;
        Line.Validate(ElseIfPlain, 'ONLYA');
        asserterror Line.Validate(ElseIfPlain, 'ONLYB');
        Data.IsNotFoundIn('MRA A');
    end;

    [Test]
    procedure ElseIfPlain_Y()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(ElseIfPlain, 'ONLYB');
        asserterror Line.Validate(ElseIfPlain, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;

    [Test]
    procedure ElseIfPlain_Z()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Z;
        Line.Validate(ElseIfPlain, 'ONLYA');
        asserterror Line.Validate(ElseIfPlain, 'ONLYB');
        Data.IsNotFoundIn('MRA A');
    end;

    [Test]
    procedure CondPlain_StoredRow()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Id := 1;
        Line.Kind := Line.Kind::Y;
        Line.Insert();
        Line.Get(1);
        Line.Validate(CondPlain, 'ONLYB');
        Line.Modify();
        Line.Get(1);
        Data.AreEqual('ONLYB', Line.CondPlain);
    end;
}

codeunit 79521 "MRA Unmixed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondCond_X()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::X;
        Line.Validate(CondCond, 'ONLYA');
        asserterror Line.Validate(CondCond, 'ONLYB');
        Data.IsNotFoundIn('MRA A');
    end;

    [Test]
    procedure CondCond_Y()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondCond, 'ONLYB');
        asserterror Line.Validate(CondCond, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;

    [Test]
    procedure CondCond_Z()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Z;
        Line.Validate(CondCond, 'NONE');
    end;
}

codeunit 79522 "MRA PlainCond"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure PlainCond()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(PlainCond, 'ONLYA');
        asserterror Line.Validate(PlainCond, 'ONLYB');
        Data.IsNotFoundIn('MRA A');
    end;
}

codeunit 79523 "MRA CondWhere"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondWhere()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondWhere, 'ONLYB');
    end;
}

codeunit 79524 "MRA CondNamed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondNamed()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondNamed, 'ONLYB');
        asserterror Line.Validate(CondNamed, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;
}

codeunit 79525 "MRA CondFilter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondFilter()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondFilter, 'ONLYB');
        asserterror Line.Validate(CondFilter, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;
}

codeunit 79526 "MRA CondEnum"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondEnum()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.EnumKind := Line.EnumKind::Y;
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondEnum, 'ONLYB');
        asserterror Line.Validate(CondEnum, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;
}

codeunit 79527 "MRA CondTwo"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondTwo()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondTwo, 'ONLYB');
        asserterror Line.Validate(CondTwo, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;
}

codeunit 79528 "MRA CondInteger"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondInteger()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondInteger, 2);
        asserterror Line.Validate(CondInteger, 1);
        Data.IsNotFoundIn('MRA Int B');
    end;
}

codeunit 79529 "MRA CondText"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondText()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondText, 'ONLYB');
        asserterror Line.Validate(CondText, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;
}

codeunit 79530 "MRA CondElse"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondElse()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondElse, 'ONLYB');
        asserterror Line.Validate(CondElse, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;
}

codeunit 79531 "MRA NoOwn"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure NoOwn()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(NoOwn, 'ONLYB');
        asserterror Line.Validate(NoOwn, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;
}

codeunit 79532 "MRA CondCondPlain"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondCondPlain()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondCondPlain, 'ONLYB');
        asserterror Line.Validate(CondCondPlain, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;
}

codeunit 79533 "MRA CondOtherApp"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondOtherApp()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondOtherApp, 'ONLYB');
        asserterror Line.Validate(CondOtherApp, 'ONLYA');
        Data.IsNotFoundIn('MRA Other B');
    end;
}

codeunit 79534 "MRA CondFlowFilter"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CondFlowFilter()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondFlowFilter, 'ONLYB');
        asserterror Line.Validate(CondFlowFilter, 'ONLYA');
        Data.IsNotFoundIn('MRA B');
    end;
}

codeunit 79535 "MRA ReversedIds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure ReversedIds()
    var
        Line: Record "MRA Reversed";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(Ref, 'BOTH');
    end;
}

codeunit 79536 "MRA TableOfOtherApp"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure TableOfOtherApp()
    var
        Line: Record "MRA Other Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::Y;
        Line.Validate(Ref, 'ONLYB');
    end;
}

codeunit 79537 "MRA FieldRefRelation"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure FieldRefRelation()
    var
        Line: Record "MRA Line"; Ref: RecordRef;
    begin
        Data.Seed();
        Line.Kind := Line.Kind::X;
        Ref.GetTable(Line);
        Data.AreEqual('79500', Format(Ref.Field(10).Relation, 0, 9));
    end;
}

codeunit 79538 "MRA RecordRelation"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RecordRelation()
    var
        Line: Record "MRA Line";
    begin
        Data.Seed();
        Line.Kind := Line.Kind::X;
        Data.AreEqual('79500', Format(Line.Relation(CondPlain), 0, 9));
    end;
}

codeunit 79539 "MRA FieldTable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure FieldTable()
    var
        F: Record Field;
    begin
        Data.Seed();
        F.Get(Database::"MRA Line", 10);
        Data.AreEqual('0', Format(F.RelationTableNo));
    end;
}

codeunit 79540 "MRA CardSetValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure CardSetValue()
    var
        Card: TestPage "MRA Card";
    begin
        Data.Seed();
        Card.OpenNew();
        Card.Id.SetValue(1);
        Card.CondPlain.SetValue('ONLYA');
        Card.Close();
    end;
}

codeunit 79541 "MRA ListSetValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure ListSetValue()
    var
        List: TestPage "MRA List";
    begin
        Data.Seed();
        List.OpenNew();
        List.Id.SetValue(1);
        List.CondPlain.SetValue('ONLYA');
        List.Close();
    end;
}

codeunit 79542 "MRA CardLookup"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    [HandlerFunctions('PickA')]
    procedure CardLookup()
    var
        Card: TestPage "MRA Card";
    begin
        Data.Seed();
        Card.OpenNew();
        Card.Id.SetValue(1);
        Card.CondPlain.Lookup();
        Card.Close();
    end;

    [ModalPageHandler]
    procedure PickA(var List: TestPage "MRA A List")
    begin
        List.First();
        List.OK().Invoke();
    end;
}

codeunit 79543 "MRA XmlPortImport"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure XmlPortImport()
    var
        Line: Record "MRA Line"; Blob: Codeunit "MRA Stream";
    begin
        Data.Seed();
        Blob.Import('<Root><Line Id="1" Ref="ONLYA" /></Root>');
        Line.Get(1);
        Data.AreEqual('ONLYA', Line.CondPlain);
    end;
}

codeunit 79544 "MRA RenameEarlierText"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameEarlierText()
    var
        Line: Record "MRA Line"; Related: Record "MRA A";
    begin
        Data.Seed();
        Line.Id := 1;
        Line.Kind := Line.Kind::X;
        Line.Validate(CondPlain, 'BOTH');
        Line.Insert();
        Related.Get('BOTH');
        Related.Rename('NEW');
        Line.Get(1);
        Data.AreEqual('NEW', Line.CondPlain);
    end;
}

codeunit 79545 "MRA RenameLastText"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameLastText()
    var
        Line: Record "MRA Line"; Related: Record "MRA B";
    begin
        Data.Seed();
        Line.Id := 1;
        Line.Kind := Line.Kind::Y;
        Line.Validate(CondPlain, 'BOTH');
        Line.Insert();
        Related.Get('BOTH');
        Related.Rename('NEW');
        Line.Get(1);
        Data.AreEqual('NEW', Line.CondPlain);
    end;
}

codeunit 79546 "MRA RenameNoOwn"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameNoOwn()
    var
        Line: Record "MRA Rename NoOwn"; Related: Record "MRA A";
    begin
        Data.Seed();
        Line.Id := 1;
        Line.Ref := 'BOTH';
        Line.Insert();
        Related.Get('BOTH');
        Related.Rename('NEW');
    end;
}

codeunit 79547 "MRA RenameEarlierOtherValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameEarlierOtherValue()
    var
        Line: Record "MRA Rename"; Related: Record "MRA A";
    begin
        Data.Seed();
        Line.Id := 1;
        Line.Ref := 'ONLYB';
        Line.Insert();
        Related.Get('BOTH');
        Related.Rename('NEW');
        Line.Get(1);
        Data.AreEqual('ONLYB', Line.Ref);
    end;
}

codeunit 79548 "MRA RenameEarlierFails"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameEarlierFails()
    var
        Line: Record "MRA Rename"; Related: Record "MRA A";
    begin
        Data.Seed();
        Line.Id := 1;
        Line.Ref := 'BOTH';
        Line.Insert();
        Related.Get('BOTH');
        asserterror Related.Rename('ONLYA');
        if StrPos(GetLastErrorText(), 'already exists') = 0 then
            Error(GetLastErrorText());
    end;
}

codeunit 79549 "MRA RenameEarlierToBlank"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameEarlierToBlank()
    var
        Related: Record "MRA A";
    begin
        Data.Seed();
        Related.Get('BOTH');
        asserterror Related.Rename('');
        if StrPos(GetLastErrorText(), 'cannot be renamed') = 0 then
            Error(GetLastErrorText());
    end;
}

codeunit 79550 "MRA RenameEarlierLongKey"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameEarlierLongKey()
    var
        Related: Record "MRA A";
    begin
        Data.Seed();
        Related.Get('BOTH');
        Related.Rename('LONGER THAN FIVE');
        Related.Get('LONGER THAN FIVE');
    end;
}

codeunit 79551 "MRA RenameNamedInCondition"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameNamedInCondition()
    var
        Line: Record "MRA Rename"; Kind: Record "MRA Word";
    begin
        Data.Seed();
        Line.Id := 1;
        Line.Ref := 'BOTH';
        Line.Insert();
        Kind.Code := 'BOTH';
        Kind.Insert();
        Kind.Rename('NEW');
        Line.Get(1);
        Data.AreEqual('BOTH', Line.Ref);
    end;
}

codeunit 79552 "MRA RenameNoValidateRelation"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameNoValidateRelation()
    var
        Line: Record "MRA Rename"; Related: Record "MRA A";
    begin
        Data.Seed();
        Line.Id := 1;
        Line.Free := 'BOTH';
        Line.Insert();
        Related.Get('BOTH');
        Related.Rename('NEW');
        Line.Get(1);
        Data.AreEqual('BOTH', Line.Free);
    end;
}

codeunit 79553 "MRA RenameCondHolds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameCondHolds()
    var
        Arm: Record "MRA Arm"; A: Record "MRA A";
    begin
        Data.Seed();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::X;
        Arm.Item := 'I1';
        Arm.Cond := 'BOTH';
        Arm.Insert();
        A.Get('BOTH');
        A.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('NEW', Arm.Cond);
    end;
}

codeunit 79554 "MRA RenameCondFails"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameCondFails()
    var
        Arm: Record "MRA Arm"; A: Record "MRA A";
    begin
        Data.Seed();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::Y;
        Arm.Item := 'I1';
        Arm.Cond := 'BOTH';
        Arm.Insert();
        A.Get('BOTH');
        A.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('BOTH', Arm.Cond);
    end;
}

codeunit 79555 "MRA RenameNoOwnCondFails"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameNoOwnCondFails()
    var
        Arm: Record "MRA Arm"; A: Record "MRA A";
    begin
        Data.Seed();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::Y;
        Arm.Item := 'I1';
        Arm.NoOwn := 'BOTH';
        Arm.Insert();
        A.Get('BOTH');
        A.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('BOTH', Arm.NoOwn);
    end;
}

codeunit 79556 "MRA RenameNoOwnCondHolds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameNoOwnCondHolds()
    var
        Arm: Record "MRA Arm"; A: Record "MRA A";
    begin
        Data.Seed();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::X;
        Arm.Item := 'I1';
        Arm.NoOwn := 'BOTH';
        Arm.Insert();
        A.Get('BOTH');
        A.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('NEW', Arm.NoOwn);
    end;
}

codeunit 79557 "MRA RenameMiddleArm"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameMiddleArm()
    var
        Arm: Record "MRA Arm"; B: Record "MRA B";
    begin
        Data.Seed();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::Y;
        Arm.Item := 'I1';
        Arm.Middle := 'BOTH';
        Arm.Insert();
        B.Get('BOTH');
        B.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('NEW', Arm.Middle);
    end;
}

codeunit 79558 "MRA RenameElseArm"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameElseArm()
    var
        Arm: Record "MRA Arm"; B: Record "MRA B";
    begin
        Data.Seed();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::Y;
        Arm.Item := 'I1';
        Arm.ElseArm := 'BOTH';
        Arm.Insert();
        B.Get('BOTH');
        B.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('NEW', Arm.ElseArm);
    end;
}

codeunit 79559 "MRA RenameFilterHolds"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameFilterHolds()
    var
        Arm: Record "MRA Arm"; A: Record "MRA A";
    begin
        Data.Seed();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::Y;
        Arm.Item := 'I1';
        Arm.Filtered := 'BOTH';
        Arm.Insert();
        A.Get('BOTH');
        A.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('NEW', Arm.Filtered);
    end;
}

codeunit 79560 "MRA RenameFilterFails"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameFilterFails()
    var
        Arm: Record "MRA Arm"; A: Record "MRA A";
    begin
        Data.Seed();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::Z;
        Arm.Item := 'I1';
        Arm.Filtered := 'BOTH';
        Arm.Insert();
        A.Get('BOTH');
        A.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('BOTH', Arm.Filtered);
    end;
}

codeunit 79561 "MRA RenameWhereTakes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameWhereTakes()
    var
        Arm: Record "MRA Arm"; Parent: Record "MRA Parent";
    begin
        Data.Seed();
        Parent.Code := 'BOTH';
        Parent.Blocked := false;
        Parent.Item := 'I1';
        Parent.Insert();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::X;
        Arm.Item := 'I1';
        Arm.Blocked := 'BOTH';
        Arm.Insert();
        Parent.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('NEW', Arm.Blocked);
    end;
}

codeunit 79562 "MRA RenameWhereLeavesOut"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameWhereLeavesOut()
    var
        Arm: Record "MRA Arm"; Parent: Record "MRA Parent";
    begin
        Data.Seed();
        Parent.Code := 'BOTH';
        Parent.Blocked := true;
        Parent.Item := 'I1';
        Parent.Insert();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::X;
        Arm.Item := 'I1';
        Arm.Blocked := 'BOTH';
        Arm.Insert();
        Parent.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('BOTH', Arm.Blocked);
    end;
}

codeunit 79563 "MRA RenameLinkMatches"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameLinkMatches()
    var
        Arm: Record "MRA Arm"; Parent: Record "MRA Parent";
    begin
        Data.Seed();
        Parent.Code := 'BOTH';
        Parent.Blocked := false;
        Parent.Item := 'I1';
        Parent.Insert();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::X;
        Arm.Item := 'I1';
        Arm.Linked := 'BOTH';
        Arm.Insert();
        Parent.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('NEW', Arm.Linked);
    end;
}

codeunit 79564 "MRA RenameLinkDiffers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameLinkDiffers()
    var
        Arm: Record "MRA Arm"; Parent: Record "MRA Parent";
    begin
        Data.Seed();
        Parent.Code := 'BOTH';
        Parent.Blocked := false;
        Parent.Item := 'I2';
        Parent.Insert();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::X;
        Arm.Item := 'I1';
        Arm.Linked := 'BOTH';
        Arm.Insert();
        Parent.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('BOTH', Arm.Linked);
    end;
}

codeunit 79565 "MRA RenameOtherKeyField"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameOtherKeyField()
    var
        Arm: Record "MRA Arm"; Keyed: Record "MRA Keyed";
    begin
        Data.Seed();
        Keyed.Grp := 'G1';
        Keyed.Code := 'BOTH';
        Keyed.Insert();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::X;
        Arm.Item := 'I1';
        Arm.Keyed := 'G1';
        Arm.Insert();
        Keyed.Rename('G2', 'BOTH');
        Arm.Get(1);
        Data.AreEqual('G1', Arm.Keyed);
    end;
}

codeunit 79566 "MRA RenameRelatedKeyField"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameRelatedKeyField()
    var
        Arm: Record "MRA Arm"; Keyed: Record "MRA Keyed";
    begin
        Data.Seed();
        Keyed.Grp := 'G1';
        Keyed.Code := 'BOTH';
        Keyed.Insert();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::X;
        Arm.Item := 'I1';
        Arm.Keyed := 'BOTH';
        Arm.Insert();
        Keyed.Rename('G1', 'NEW');
        Arm.Get(1);
        Data.AreEqual('NEW', Arm.Keyed);
    end;
}

codeunit 79567 "MRA RenameFieldOfThatName"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameFieldOfThatName()
    var
        Arm: Record "MRA Arm"; Color: Record "MRA Color";
    begin
        Data.Seed();
        Color.Code := 'BOTH';
        Color.Insert();
        Arm.Id := 1;
        Arm.Kind := Arm.Kind::X;
        Arm.Item := 'I1';
        Arm.Named := 'BOTH';
        Arm.Insert();
        Color.Rename('NEW');
        Arm.Get(1);
        Data.AreEqual('BOTH', Arm.Named);
    end;
}

codeunit 79568 "MRA RenameEarlierNoRows"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "MRA Data";

    [Test]
    procedure RenameEarlierNoRows()
    var
        Related: Record "MRA A";
    begin
        Data.Seed();
        Related.Get('BOTH');
        Related.Rename('NEW');
        Related.Get('NEW');
    end;
}

codeunit 79569 "MRA Stream"
{
    procedure Import(Xml: Text)
    var
        Holder: Record "MRA Blob" temporary;
        Out: OutStream;
        InS: InStream;
    begin
        Holder.Data.CreateOutStream(Out);
        Out.WriteText(Xml);
        Holder.Data.CreateInStream(InS);
        Xmlport.Import(Xmlport::"MRA Import", InS);
    end;
}

table 79518 "MRA Blob"
{
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
