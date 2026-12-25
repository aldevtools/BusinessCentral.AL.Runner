table 50700 "NB Code"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Other; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50701 "NB Int"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Other; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50702 "NB Pair"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Other; Code[10]) { }
    }
    keys
    {
        key(PK; Id, Other) { Clustered = true; }
    }
}

table 50703 "NB Relation"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Code[10]) { TableRelation = "NB Code".Id; ValidateTableRelation = false; }
        field(2; Name; Text[30]) { }
        field(3; Other; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50704 "NB Listened"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Other; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50705 "NB Text"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Text[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Other; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 50706 "NB Code Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50707 "NB Int Card"
{
    PageType = Card;
    SourceTable = "NB Int";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50708 "NB Pair Card"
{
    PageType = Card;
    SourceTable = "NB Pair";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50709 "NB Relation Card"
{
    PageType = Card;
    SourceTable = "NB Relation";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50710 "NB Listened Card"
{
    PageType = Card;
    SourceTable = "NB Listened";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50711 "NB Text Card"
{
    PageType = Card;
    SourceTable = "NB Text";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50712 "NB Trigger Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Error('page trigger ran');
                end;
            }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50713 "NB Editable Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; Editable = true; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

codeunit 50714 "NB Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB Listened", OnAfterValidateEvent, Id, false, false)]
    local procedure OnAfterId(var Rec: Record "NB Listened")
    begin
        Error('subscriber ran');
    end;
}

page 50714 "NB Closed Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;
}

page 50716 "NB Code List"
{
    PageType = List;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 50717 "NB Temp Part"
{
    PageType = ListPart;
    SourceTable = "NB Code";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Id := 'H';
        Rec.Insert();
    end;
}

page 50718 "NB Part Host"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NB Temp Part") { ApplicationArea = All; }
        }
    }
}

page 50719 "NB Doc Host"
{
    PageType = Document;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NB Temp Part") { ApplicationArea = All; }
        }
    }
}

page 50720 "NB Modify Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnModifyRecord(): Boolean
    begin
        exit(true);
    end;
}

page 50721 "NB New Trigger Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;
}

page 50722 "NB NoModify Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ModifyAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50723 "NB Init Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnInit()
    begin
        CurrPage.Editable(true);
    end;
}

page 50724 "NB Temp Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Id := 'H';
        Rec.Insert();
    end;
}

page 50725 "NB Temp Filter Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Id := 'H';
        Rec.Insert();
        Rec.SetRange(Id, 'H');
    end;
}

page 50726 "NB Temp Changed Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Id := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Rec.Name := 'unsaved';
    end;
}

page 50727 "NB Temp Host With Part"
{
    PageType = Card;
    SourceTable = "NB Code";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NB Temp Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Id := 'H';
        Rec.Insert();
    end;
}

page 50728 "NB Extended Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

pageextension 50729 "NB Extended Card Ext" extends "NB Extended Card"
{
    ModifyAllowed = false;
}

page 50730 "NB Lookup Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.LookupMode(true);
    end;
}

page 50731 "NB Dialog Page"
{
    PageType = StandardDialog;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

table 50732 "NB Validated"
{
    fields
    {
        field(1; Id; Code[10])
        {
            trigger OnValidate()
            begin
            end;
        }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

page 50733 "NB Validated Card"
{
    PageType = Card;
    SourceTable = "NB Validated";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

page 50734 "NB Stored Part"
{
    PageType = ListPart;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 50735 "NB Two Part Host"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NB Stored Part") { ApplicationArea = All; }
            part(Temps; "NB Temp Part") { ApplicationArea = All; }
        }
    }
}

page 50736 "NB Dialog Host"
{
    PageType = StandardDialog;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            part(Lines; "NB Temp Part") { ApplicationArea = All; }
        }
    }
}

page 50741 "NB Hidden Part Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
            field(OtherCtl; Rec.Other) { ApplicationArea = All; }
            part(Lines; "NB Stored Part") { ApplicationArea = All; Visible = ShowLines; }
        }
    }

    var
        ShowLines: Boolean;
}

page 50742 "NB Temp Close Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Id := 'H';
        Rec.Insert();
    end;

    trigger OnClosePage()
    begin
    end;
}

table 50743 "NB Ext Code"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

tableextension 50744 "NB Ext Code Ext" extends "NB Ext Code"
{
    trigger OnBeforeRename()
    begin
    end;
}

page 50745 "NB Temp Ext Card"
{
    PageType = Card;
    SourceTable = "NB Ext Code";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Id := 'H';
        Rec.Insert();
    end;
}

codeunit 50746 "NB Temp Holder"
{
    SingleInstance = true;

    var
        Store: Record "NB Code" temporary;

    procedure Give(var PageRec: Record "NB Code" temporary)
    begin
        Store.DeleteAll();
        PageRec.Copy(Store, true);
    end;

    procedure Take(var PageRec: Record "NB Code" temporary)
    begin
        Store.Copy(PageRec, true);
    end;

    procedure Has(Id: Code[10]): Boolean
    begin
        exit(Store.Get(Id));
    end;
}

page 50747 "NB Temp Given Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Holder: Codeunit "NB Temp Holder";
    begin
        Holder.Give(Rec);
        Rec.Id := 'H';
        Rec.Insert();
    end;
}

page 50748 "NB Temp Taken Card"
{
    PageType = Card;
    SourceTable = "NB Code";
    SourceTableTemporary = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Holder: Codeunit "NB Temp Holder";
    begin
        Holder.Take(Rec);
        Rec.Id := 'H';
        Rec.Insert();
    end;
}

codeunit 50715 "NB Tests"
{
    Subtype = Test;

    [Test]
    procedure CodeKeyServed()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure CodeKeyTooLongServed()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenView();
        P.IdCtl.SetValue('ABCDEFGHIJK');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure IntegerKey()
    var
        R: Record "NB Int";
        P: TestPage "NB Int Card";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue(2);
        if P.IdCtl.Value() <> '1' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure TextKey()
    var
        R: Record "NB Text";
        P: TestPage "NB Text Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure CompositeKey()
    var
        R: Record "NB Pair";
        P: TestPage "NB Pair Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure RelationKey()
    var
        R: Record "NB Relation";
        P: TestPage "NB Relation Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure SubscribedKey()
    var
        R: Record "NB Listened";
        P: TestPage "NB Listened Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure PageTriggerKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Trigger Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure EditablePropertyKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Editable Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure ValueAssignmentKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.Value := 'K';
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure NewRowKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenNew();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'K' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure NonKeyField()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.NameCtl.SetValue('typed');
        P.Close();
        R.Get('H');
        if R.Name <> 'typed' then
            Error('name %1', R.Name);
    end;

    [Test]
    procedure NewRowSavedThenKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenNew();
        P.IdCtl.SetValue('K');
        P.NameCtl.SetValue('typed');
        P.IdCtl.SetValue('L');
        Error('value %1, rows %2', P.IdCtl.Value(), R.Count());
    end;

    [Test]
    procedure EmptyViewKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        P.OpenView();
        P.IdCtl.SetValue('K');
    end;

    [Test]
    procedure EditableCallKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Closed Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;

    [Test]
    procedure ListKeyServed()
    var
        R: Record "NB Code";
        P: TestPage "NB Code List";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;

    [Test]
    procedure TempPartKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Part Host";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.Lines.IdCtl.SetValue('K');
        if P.Lines.IdCtl.Value() <> 'H' then
            Error('value %1', P.Lines.IdCtl.Value());
    end;

    [Test]
    procedure ModifyTriggerKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Modify Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;

    [Test]
    procedure InitEditableKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Init Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;

    [Test]
    procedure DocumentHostPartKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Doc Host";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.Lines.IdCtl.SetValue('K');
        if P.Lines.IdCtl.Value() <> 'H' then
            Error('value %1', P.Lines.IdCtl.Value());
    end;

    [Test]
    procedure NewRecordTriggerKey()
    var
        R: Record "NB Code";
        P: TestPage "NB New Trigger Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;

    [Test]
    procedure PagePropertyKey()
    var
        R: Record "NB Code";
        P: TestPage "NB NoModify Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;

    [Test]
    procedure PendingEditKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.NameCtl.SetValue('n');
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;

    [Test]
    procedure ViewActionKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.View().Invoke();
        P.Edit().Invoke();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;

    [Test]
    procedure TempCardKeyServed()
    var
        P: TestPage "NB Temp Card";
    begin
        P.OpenView();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure TempHostWithPartKeyServed()
    var
        P: TestPage "NB Temp Host With Part";
    begin
        P.OpenView();
        P.IdCtl.SetValue('ABCDEFGHIJK');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure TempHostWithPartOpenEditKey()
    var
        P: TestPage "NB Temp Host With Part";
    begin
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure TempFilterLeftKey()
    var
        P: TestPage "NB Temp Filter Card";
    begin
        P.OpenView();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure TempChangedRecKey()
    var
        P: TestPage "NB Temp Changed Card";
    begin
        P.OpenView();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure ExtensionPropertyKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Extended Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;

    [Test]
    procedure LookupPageKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Lookup Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;

    [Test]
    procedure DialogPageKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Dialog Page";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;

    [Test]
    procedure ValidatedKey()
    var
        R: Record "NB Validated";
        P: TestPage "NB Validated Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> 'H' then
            Error('value %1', P.IdCtl.Value());
    end;

    [Test]
    procedure PendingHostThenPartKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Part Host";
        Shown: Text;
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        Shown := P.Lines.IdCtl.Value();
        P.NameCtl.SetValue('typed');
        P.Lines.IdCtl.SetValue('K');
        R.Get('H');
        if R.Name <> 'typed' then
            Error('name %1, part %2', R.Name, Shown);
    end;

    [Test]
    procedure SiblingPendingPartKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Two Part Host";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.Lines.NameCtl.SetValue('typed');
        P.Temps.IdCtl.SetValue('K');
        R.Get('H');
        if R.Name <> 'typed' then
            Error('name %1', R.Name);
    end;

    [Test]
    procedure UnsavedHostPartKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Part Host";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenNew();
        P.IdCtl.SetValue('N');
        P.Lines.IdCtl.SetValue('K');
        if not R.Get('N') then
            Error('host not stored');
    end;
}

codeunit 50737 "NB Dialog Host Tests"
{
    Subtype = Test;

    [Test]
    procedure DialogHostPartKey()
    var
        R: Record "NB Code";
        P: TestPage "NB Dialog Host";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.Lines.IdCtl.SetValue('K');
        if P.Lines.IdCtl.Value() <> 'H' then
            Error('value %1', P.Lines.IdCtl.Value());
    end;
}

page 50738 "NB FactBox Host"
{
    PageType = Card;
    SourceTable = "NB Code";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Lines; "NB Temp Part") { ApplicationArea = All; }
        }
    }
}

codeunit 50739 "NB Blank Key Tests"
{
    Subtype = Test;

    [Test]
    procedure BlankKeyListOpenNew()
    var
        R: Record "NB Code";
        P: TestPage "NB Code List";
    begin
        R.DeleteAll();
        P.OpenNew();
        P.NameCtl.SetValue('typed');
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> '' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure BlankKeyHiddenPartCard()
    var
        R: Record "NB Code";
        P: TestPage "NB Hidden Part Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.New();
        P.NameCtl.SetValue('typed');
        P.OtherCtl.SetValue('x');
        P.IdCtl.SetValue('K');
        if P.IdCtl.Value() <> '' then
            Error('value %1', P.IdCtl.Value());
        P.Close();
    end;

    [Test]
    procedure TempWriteThenClose()
    var
        P: TestPage "NB Temp Card";
    begin
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        P.Close();
    end;

    [Test]
    procedure TempWriteThenCloseTrigger()
    var
        P: TestPage "NB Temp Close Card";
    begin
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        P.Close();
    end;

    [Test]
    procedure StoredWriteThenClose()
    var
        R: Record "NB Code";
        P: TestPage "NB Code Card";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        P.Close();
        if not R.Get('H') then
            Error('renamed');
    end;

    [Test]
    procedure TempExtTriggerWriteThenClose()
    var
        P: TestPage "NB Temp Ext Card";
    begin
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        P.Close();
    end;

    [Test]
    procedure TempLongWriteThenClose()
    var
        P: TestPage "NB Temp Card";
    begin
        P.OpenEdit();
        P.IdCtl.SetValue('ABCDEFGHIJK');
        P.Close();
    end;

    [Test]
    procedure TempGivenTableWriteThenClose()
    var
        Holder: Codeunit "NB Temp Holder";
        P: TestPage "NB Temp Given Card";
    begin
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        P.Close();
        if not Holder.Has('H') then
            Error('renamed');
    end;

    [Test]
    procedure TempTakenTableWriteThenClose()
    var
        Holder: Codeunit "NB Temp Holder";
        P: TestPage "NB Temp Taken Card";
    begin
        P.OpenEdit();
        P.IdCtl.SetValue('K');
        P.Close();
        if not Holder.Has('H') then
            Error('renamed');
    end;
}

codeunit 50740 "NB FactBox Tests"
{
    Subtype = Test;

    [Test]
    procedure FactBoxPartKey()
    var
        R: Record "NB Code";
        P: TestPage "NB FactBox Host";
    begin
        R.DeleteAll();
        R.Id := 'H';
        R.Insert();
        P.OpenEdit();
        P.Lines.IdCtl.SetValue('K');
        if P.Lines.IdCtl.Value() <> 'K' then
            Error('value %1', P.Lines.IdCtl.Value());
    end;
}
