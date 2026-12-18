table 97920 "FNN Row" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { Caption = 'Quantity'; } } keys { key(PK; No) { } } }
table 97921 "FNN Row Two" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97922 "FNN Row Three" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97923 "FNN Row Four" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97925 "FNN Row Five" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97926 "FNN Row Six" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97927 "FNN Row Seven" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97928 "FNN Row Eight" { fields { field(1; No; Integer) { } field(2; Name; Text[20]) { } } keys { key(PK; No) { } } }

table 97929 "FNN Row Nine" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97930 "FNN Row Ten" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97931 "FNN Row Eleven" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97932 "FNN Row Twelve" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97934 "FNN Row Thirteen" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97935 "FNN Row Fourteen" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97936 "FNN Row Fifteen" { fields { field(1; Cd; Code[20]) { } field(2; Qty; Integer) { } } keys { key(PK; Cd) { } } }
table 97937 "FNN Row Sixteen" { fields { field(1; No; Integer) { } field(2; Id; Guid) { } } keys { key(PK; No) { } } }
table 97938 "FNN Row Seventeen" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
tableextension 97939 "FNN Row Seventeen Ext" extends "FNN Row Seventeen" { trigger OnInsert() begin end; }
table 97940 "FNN Row Eighteen" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97941 "FNN Row Nineteen" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97943 "FNN Row Twenty" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } trigger OnInsert() begin end; }
table 97944 "FNN Row Twentyone" { fields { field(1; Posted; Date) { } field(2; Qty; Integer) { } } keys { key(PK; Posted) { } } }
table 97945 "FNN Row Twentytwo" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
tableextension 97946 "FNN Row Twentytwo Ext" extends "FNN Row Twentytwo" { fields { field(97946; ExtQty; Integer) { } } }
codeunit 97942 "FNN Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"FNN Row Nineteen", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "FNN Row Nineteen")
    begin
    end;
}
page 97933 "FNN Rows" { PageType = List; SourceTable = "FNN Row Twelve"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(No; Rec.No) { } field(Qty; Rec.Qty) { } } } }
    trigger OnOpenPage() begin Rec.FilterGroup(1); Rec.SetRange(Qty, 3, 5); Rec.FilterGroup(0); end; }
codeunit 97924 "FNN Tests"
{
    Subtype = Test;

    [Test]
    procedure FieldNo_FreshVariable_OtherHoldsGroup1()
    var R: Record "FNN Row"; Other: Record "FNN Row";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure TableName_FreshVariable_OtherHoldsGroup1()
    var R: Record "FNN Row Two"; Other: Record "FNN Row Two";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.TableName() <> 'FNN Row Two' then Error('TableName');
    end;

    [Test]
    procedure FieldCaption_FreshVariable_OtherHoldsGroup1()
    var R: Record "FNN Row Three"; Other: Record "FNN Row Three";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.FieldCaption(Qty) <> 'Qty' then Error('FieldCaption');
    end;

    [Test]
    procedure TableCaption_FreshVariable_OtherHoldsGroup1()
    var R: Record "FNN Row Five"; Other: Record "FNN Row Five";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.TableCaption() <> 'FNN Row Five' then Error('TableCaption');
    end;

    [Test]
    procedure FieldName_FreshVariable_OtherHoldsGroup1()
    var R: Record "FNN Row Six"; Other: Record "FNN Row Six";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.FieldName(Qty) <> 'Qty' then Error('FieldName');
    end;

    [Test]
    procedure FieldNo_FreshVariable_SetRangeAndKeyFilterInGroup1()
    var R: Record "FNN Row Seven"; Other: Record "FNN Row Seven";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 3, 5);
        R.SetRange(No, 1, 9);
        R.FilterGroup(0);
        if Other.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_TextFilterInGroup1()
    var R: Record "FNN Row Eight"; Other: Record "FNN Row Eight";
    begin
        R.FilterGroup(1);
        R.SetFilter(Name, 'A*');
        R.FilterGroup(0);
        if Other.FieldNo(Name) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure Count_FreshVariable_OtherHoldsGroup1()
    var R: Record "FNN Row Four"; Other: Record "FNN Row Four";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.Count() <> 0 then Error('Count');
    end;
    [Test]
    procedure FieldNo_FreshVariable_FieldRefSetRangeInGroup1()
    var RecRef: RecordRef; FRef: FieldRef; Fresh: Record "FNN Row Nine";
    begin
        RecRef.Open(Database::"FNN Row Nine");
        RecRef.FilterGroup(1);
        FRef := RecRef.Field(2);
        FRef.SetRange(3, 5);
        RecRef.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_RecordRefSetViewInGroup1()
    var RecRef: RecordRef; Fresh: Record "FNN Row Ten";
    begin
        RecRef.Open(Database::"FNN Row Ten");
        RecRef.FilterGroup(1);
        RecRef.SetView('WHERE(Qty=FILTER(>=3))');
        RecRef.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_TemporaryRangeInGroup1()
    var Temp: Record "FNN Row Eleven" temporary; Fresh: Record "FNN Row Eleven";
    begin
        Temp.FilterGroup(1);
        Temp.SetRange(Qty, 3, 5);
        Temp.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_PageRecOnOpenPageInGroup1()
    var Rows: TestPage "FNN Rows"; Fresh: Record "FNN Row Twelve";
    begin
        Rows.OpenView();
        Rows.Close();
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_TemporaryRecordRefViewInGroup1()
    var RecRef: RecordRef; Fresh: Record "FNN Row Thirteen";
    begin
        RecRef.Open(Database::"FNN Row Thirteen", true);
        RecRef.FilterGroup(1);
        RecRef.SetView('WHERE(Qty=FILTER(>=3))');
        RecRef.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_StaleReaderAfterAnotherTookTheFilterBack()
    var R: Record "FNN Row Fourteen"; Taker: Record "FNN Row Fourteen";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 1);
        R.FilterGroup(0);
        Taker.FilterGroup(1);
        Taker.SetRange(Qty);
        Taker.FilterGroup(0);
        if R.FieldNo(Qty) <> 2 then Error('FieldNo group 0');
        R.FilterGroup(1);
        if R.FieldNo(Qty) <> 2 then Error('FieldNo group 1');
    end;

    [Test]
    procedure FieldNo_FreshVariable_CodePrimaryKeyFilterStaysRefused()
    var R: Record "FNN Row Fifteen"; Fresh: Record "FNN Row Fifteen";
    begin
        R.FilterGroup(1);
        R.SetRange(Cd, 'A', 'C');
        R.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_GuidFilterStaysRefused()
    var R: Record "FNN Row Sixteen"; Fresh: Record "FNN Row Sixteen";
    begin
        R.FilterGroup(1);
        R.SetRange(Id, CreateGuid());
        R.FilterGroup(0);
        if Fresh.FieldNo(Id) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_TableExtensionTriggerStaysRefused()
    var R: Record "FNN Row Seventeen"; Fresh: Record "FNN Row Seventeen";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 1);
        R.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_TableOwnTriggerStaysRefused()
    var R: Record "FNN Row Twenty"; Fresh: Record "FNN Row Twenty";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 1);
        R.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_DatePrimaryKeyFilterStaysRefused()
    var R: Record "FNN Row Twentyone"; Fresh: Record "FNN Row Twentyone";
    begin
        R.FilterGroup(1);
        R.SetRange(Posted, 20260101D);
        R.FilterGroup(0);
        if Fresh.FieldNo(Posted) <> 1 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_TableExtensionFieldFilterStaysRefused()
    var R: Record "FNN Row Twentytwo"; Fresh: Record "FNN Row Twentytwo";
    begin
        R.FilterGroup(1);
        R.SetRange(ExtQty, 1);
        R.FilterGroup(0);
        if Fresh.FieldNo(ExtQty) <> 97946 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_TemporaryRecordRefSingleValueInGroup1()
    var RecRef: RecordRef; FRef: FieldRef; Fresh: Record "FNN Row Eighteen";
    begin
        RecRef.Open(Database::"FNN Row Eighteen", true);
        RecRef.FilterGroup(1);
        FRef := RecRef.Field(2);
        FRef.SetRange(3);
        RecRef.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_TableWithSubscriberStaysRefused()
    var R: Record "FNN Row Nineteen"; Fresh: Record "FNN Row Nineteen";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 1);
        R.FilterGroup(0);
        if Fresh.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;
}
