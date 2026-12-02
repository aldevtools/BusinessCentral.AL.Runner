table 50100 "NB BHT Value"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Attribute ID"; Integer) { }
        field(2; ID; Integer) { }
        field(6; Blocked; Boolean) { }
        field(3; Value; Text[250])
        {
            trigger OnValidate()
            var
                Log: Codeunit "NB BHT Log";
                Mode: Text;
            begin
                Mode := Log.Mode();
                case Mode of
                    'plain':
                        CheckValueUniqueness(Rec, Value);
                    'testfield':
                        begin
                            TestField(Value);
                            CheckValueUniqueness(Rec, Value);
                        end;
                    'xrec':
                        begin
                            if xRec.Value = Value then
                                exit;
                            CheckValueUniqueness(Rec, Value);
                        end;
                    'confirm':
                        begin
                            if HasBeenUsed() then
                                if not Confirm('Rename the used value?') then
                                    Error('');
                            CheckValueUniqueness(Rec, Value);
                        end;
                    'testfield-other':
                        begin
                            TestField("Attribute ID");
                            CheckValueUniqueness(Rec, Value);
                        end;
                    'tryfn':
                        if not TryCheck(Rec, Value) then
                            Error('exists');
                    'full':
                        begin
                            if xRec.Value = Value then
                                exit;
                            TestField(Value);
                            if HasBeenUsed() then
                                if not Confirm('Rename the used value?') then
                                    Error('');
                            CheckValueUniqueness(Rec, Value);
                            DeleteTranslationsConditionally(xRec, Value);
                        end;
                end;
            end;
        }
    }

    keys
    {
        key(PK; "Attribute ID", ID) { Clustered = true; }
        key(Key2; Value) { }
    }

    procedure HasBeenUsed(): Boolean
    var
        Map: Record "NB BHT Map";
        Used: Boolean;
    begin
        Map.SetRange("Attribute ID", "Attribute ID");
        Map.SetRange("Value ID", ID);
        Used := not Map.IsEmpty();
        OnAfterHasBeenUsed(Rec, Used);
        exit(Used);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterHasBeenUsed(var ItemAttributeValue: Record "NB BHT Value"; var Used: Boolean)
    begin
    end;

    local procedure CheckValueUniqueness(ItemAttributeValue: Record "NB BHT Value"; NameToCheck: Text[250])
    var
        Log: Codeunit "NB BHT Log";
    begin
        Log.Put('callee', Log.Describe(ItemAttributeValue));
        ItemAttributeValue.SetRange("Attribute ID", "Attribute ID");
        ItemAttributeValue.SetFilter(ID, '<>%1', ItemAttributeValue.ID);
        ItemAttributeValue.SetRange(Value, NameToCheck);
        if not ItemAttributeValue.IsEmpty() then
            Error('exists');
        Log.Put('own', Log.Describe(ItemAttributeValue));
    end;

    [TryFunction]
    local procedure TryCheck(ItemAttributeValue: Record "NB BHT Value"; NameToCheck: Text[250])
    begin
        CheckValueUniqueness(ItemAttributeValue, NameToCheck);
    end;

    local procedure DeleteTranslationsConditionally(ItemAttributeValue: Record "NB BHT Value"; NameToCheck: Text[250])
    var
        Log: Codeunit "NB BHT Log";
    begin
        Log.Put('xrec copy', Log.Describe(ItemAttributeValue));
        if (ItemAttributeValue.Value <> '') and (ItemAttributeValue.Value <> NameToCheck) then
            Log.Put('xrec differs', 'yes');
    end;
}

table 50101 "NB BHT Map"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Attribute ID"; Integer) { }
        field(2; "Value ID"; Integer) { }
    }

    keys
    {
        key(PK; "Attribute ID", "Value ID") { Clustered = true; }
    }
}

table 50102 "NB BHT Attr"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; ID; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; ID) { Clustered = true; }
    }

    procedure GetValues(): Text
    begin
        exit('values');
    end;

    procedure OpenValuesGroup3()
    var
        V: Record "NB BHT Value";
    begin
        V.SetRange("Attribute ID", ID);
        Page.Run(Page::"NB BHT Values G3", V);
    end;

    procedure OpenValuesWider()
    var
        V: Record "NB BHT Value";
    begin
        V.SetRange("Attribute ID", ID);
        Page.Run(Page::"NB BHT Values Wider", V);
    end;

    procedure OpenValues()
    var
        V: Record "NB BHT Value";
    begin
        V.SetRange("Attribute ID", ID);
        Page.Run(Page::"NB BHT Values", V);
    end;
}

page 50103 "NB BHT Values"
{
    DataCaptionFields = "Attribute ID";
    PageType = List;
    SourceTable = "NB BHT Value";

    layout
    {
        area(content)
        {
            repeater(Control1)
            {
                field(Value; Rec.Value) { }
                field(Blocked; Rec.Blocked) { }
            }
        }
    }

    actions
    {
        area(processing)
        {
            group(Process)
            {
                Caption = 'Process';
                action(Translations)
                {
                    ApplicationArea = All;
                    Caption = 'Translations';
                    Image = Translations;
                    RunObject = Page "NB BHT Translations";
                    RunPageLink = "Attribute ID" = field("Attribute ID"), "Value ID" = field(ID);
                    ToolTip = 'Opens translations.';
                }
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';
                actionref(Translations_Promoted; Translations)
                {
                }
            }
        }
    }

    trigger OnOpenPage()
    var
        AttributeID: Integer;
    begin
        if Rec.GetFilter("Attribute ID") <> '' then
            AttributeID := Rec.GetRangeMin("Attribute ID");
        if AttributeID <> 0 then begin
            Rec.FilterGroup(2);
            Rec.SetRange("Attribute ID", AttributeID);
            Rec.FilterGroup(0);
        end;
    end;
}

page 50107 "NB BHT Translations"
{
    PageType = List;
    SourceTable = "NB BHT Map";

    layout
    {
        area(content)
        {
            repeater(Control1)
            {
                field("Value ID"; Rec."Value ID") { }
            }
        }
    }
}

page 50104 "NB BHT Attrs"
{
    PageType = List;
    SourceTable = "NB BHT Attr";
    CardPageId = "NB BHT Attr Card";

    layout
    {
        area(content)
        {
            repeater(Control1)
            {
                field(Name; Rec.Name) { }
                field(Values; Rec.GetValues())
                {
                    trigger OnDrillDown()
                    begin
                        Rec.TestField(Name);
                        CurrPage.SaveRecord();
                        Rec.OpenValues();
                    end;
                }
            }
        }
    }
}

codeunit 50105 "NB BHT Log"
{
    SingleInstance = true;

    var
        Entries: Dictionary of [Text, Text];
        CurrentMode: Text;

    procedure Put(Slot: Text; Value: Text)
    begin
        Entries.Set(Slot, Value);
    end;

    procedure Take(Slot: Text): Text
    var
        Value: Text;
    begin
        if not Entries.Get(Slot, Value) then
            exit('(not called)');
        exit(Value);
    end;

    procedure Reset(NewMode: Text)
    begin
        Clear(Entries);
        CurrentMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurrentMode);
    end;

    procedure DescribeX(var R: Record "NB BHT Value X"): Text
    begin
        R.FilterGroup(0);
        exit(StrSubstNo('f={%1} n=%2 key=%3 asc=%4 attr=%5 id=%6 value=%7', R.GetFilters(), R.Count(), R.CurrentKey(), R.Ascending(), R."Attribute ID", R.ID, R.Value));
    end;

    procedure Describe(var R: Record "NB BHT Value"): Text
    var
        G: Integer;
        Grp: Integer;
        F: Text;
        Res: Text;
    begin
        Grp := R.FilterGroup();
        Res := 'temp=' + Format(R.IsTemporary());
        for G := -1 to 6 do begin
            R.FilterGroup(G);
            F := R.GetFilters();
            if F <> '' then
                Res += StrSubstNo(' g%1={%2}', G, F);
        end;
        R.FilterGroup(Grp);
        Res += StrSubstNo(' grp=%1 n=%2 key=%3 asc=%4', Grp, R.Count(), R.CurrentKey(), R.Ascending());
        Res += StrSubstNo(' attr=%1 id=%2 value=%3', R."Attribute ID", R.ID, R.Value);
        exit(Res + ' view=' + R.GetView());
    end;
}

page 50106 "NB BHT Attr Card"
{
    PageType = Card;
    SourceTable = "NB BHT Attr";

    layout
    {
        area(content)
        {
            group(General)
            {
                field(Name; Rec.Name) { }
                field(Values; Rec.GetValues())
                {
                    trigger OnDrillDown()
                    begin
                        Rec.TestField(Name);
                        CurrPage.SaveRecord();
                        Rec.OpenValues();
                    end;
                }
            }
        }
    }
}

report 50120 "NB BHT Sender"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "NB BHT Value")
        {
            DataItemTableView = sorting(Value) where(Blocked = const(false));

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "NB BHT Log";
            begin
                Log.Put('item', Log.Describe(Row));
                OnRowAfterGet(Row);
                CurrReport.Break();
            end;
        }
    }

    procedure CreateFrom(var R: Record "NB BHT Value")
    var
        Target: Report "NB BHT Target";
        Log: Codeunit "NB BHT Log";
    begin
        Log.Put('hand on', Log.Describe(R));
        R.SetRecFilter();
        Log.Put('after setrecfilter', Log.Describe(R));
        Target.SetTableView(R);
        Target.UseRequestPage(false);
        Target.RunModal();
    end;

    [IntegrationEvent(true, false)]
    local procedure OnRowAfterGet(R: Record "NB BHT Value")
    begin
    end;
}

report 50121 "NB BHT Target"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(T; "NB BHT Value")
        {
            trigger OnPreDataItem()
            var
                Log: Codeunit "NB BHT Log";
            begin
                Log.Put('target', Log.Describe(T));
                CurrReport.Break();
            end;
        }
    }
}

codeunit 50122 "NB BHT Sub"
{
    [EventSubscriber(ObjectType::Report, Report::"NB BHT Sender", 'OnRowAfterGet', '', true, false)]
    local procedure OnRow(R: Record "NB BHT Value"; sender: Report "NB BHT Sender")
    var
        Log: Codeunit "NB BHT Log";
    begin
        if R."Attribute ID" <> 1 then
            exit;
        sender.CreateFrom(R);
        Log.Put('subscriber after', Log.Describe(R));
    end;
}

page 50108 "NB BHT Values G3"
{
    DataCaptionFields = "Attribute ID";
    PageType = List;
    SourceTable = "NB BHT Value";

    layout
    {
        area(content)
        {
            repeater(Control1)
            {
                field(Value; Rec.Value) { }
                field(Blocked; Rec.Blocked) { }
            }
        }
    }

    actions
    {
        area(processing)
        {
            group(Process)
            {
                Caption = 'Process';
                action(Translations)
                {
                    ApplicationArea = All;
                    Caption = 'Translations';
                    Image = Translations;
                    RunObject = Page "NB BHT Translations";
                    RunPageLink = "Attribute ID" = field("Attribute ID"), "Value ID" = field(ID);
                    ToolTip = 'Opens translations.';
                }
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';
                actionref(Translations_Promoted; Translations)
                {
                }
            }
        }
    }

    trigger OnOpenPage()
    var
        AttributeID: Integer;
    begin
        if Rec.GetFilter("Attribute ID") <> '' then
            AttributeID := Rec.GetRangeMin("Attribute ID");
        if AttributeID <> 0 then begin
            Rec.FilterGroup(3);
            Rec.SetRange("Attribute ID", AttributeID);
            Rec.FilterGroup(0);
        end;
    end;
}

report 50131 "NB BHT Sender2"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "NB BHT Value")
        {
            DataItemTableView = sorting(Value) where(Blocked = const(false));

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "NB BHT Log";
            begin
                Log.Put('item', Log.Describe(Row));
                OnRowAfterGet(Row);
                CurrReport.Break();
            end;
        }
    }

    procedure CreateFrom(var R: Record "NB BHT Value")
    var
        Target: Report "NB BHT Target";
        Log: Codeunit "NB BHT Log";
    begin
        Log.Put('hand on', Log.Describe(R));
        R.SetRecFilter();
        Log.Put('after setrecfilter', Log.Describe(R));
        Target.SetTableView(R);
        Target.UseRequestPage(false);
        Target.RunModal();
    end;

    [IntegrationEvent(true, false)]
    local procedure OnRowAfterGet(R: Record "NB BHT Value")
    begin
    end;
}

report 50132 "NB BHT Sender3"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "NB BHT Value")
        {
            DataItemTableView = sorting(Value) where(Blocked = const(false));

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "NB BHT Log";
            begin
                Log.Put('item', Log.Describe(Row));
                OnRowAfterGet(Row);
                CurrReport.Break();
            end;
        }
    }

    procedure CreateFrom(var R: Record "NB BHT Value")
    var
        Target: Report "NB BHT Target";
        Log: Codeunit "NB BHT Log";
    begin
        Log.Put('hand on', Log.Describe(R));
        R.SetRecFilter();
        Log.Put('after setrecfilter', Log.Describe(R));
        Target.SetTableView(R);
        Target.UseRequestPage(false);
        Target.RunModal();
    end;

    [IntegrationEvent(true, false)]
    local procedure OnRowAfterGet(R: Record "NB BHT Value")
    begin
    end;
}

codeunit 50126 "NB BHT Sub Two"
{
    [EventSubscriber(ObjectType::Report, Report::"NB BHT Sender2", 'OnRowAfterGet', '', true, false)]
    local procedure OnRow(R: Record "NB BHT Value"; sender: Report "NB BHT Sender2")
    var
        Log: Codeunit "NB BHT Log";
    begin
        if R."Attribute ID" <> 1 then
            exit;
        sender.CreateFrom(R);
        Log.Put('subscriber after', Log.Describe(R));
    end;

    [EventSubscriber(ObjectType::Report, Report::"NB BHT Sender2", 'OnRowAfterGet', '', true, false)]
    local procedure OnRowSecond(R: Record "NB BHT Value"; sender: Report "NB BHT Sender2")
    var
        Log: Codeunit "NB BHT Log";
    begin
        Log.Put('second subscriber', 'ran');
    end;
}

codeunit 50127 "NB BHT Sub Skip"
{
    [EventSubscriber(ObjectType::Report, Report::"NB BHT Sender3", 'OnRowAfterGet', '', true, true)]
    local procedure OnRow(R: Record "NB BHT Value"; sender: Report "NB BHT Sender3")
    var
        Log: Codeunit "NB BHT Log";
    begin
        if R."Attribute ID" <> 1 then
            exit;
        sender.CreateFrom(R);
        Log.Put('subscriber after', Log.Describe(R));
    end;
}

page 50109 "NB BHT Values Wider"
{
    DataCaptionFields = "Attribute ID";
    PageType = List;
    SourceTable = "NB BHT Value";

    layout
    {
        area(content)
        {
            repeater(Control1)
            {
                field(Value; Rec.Value) { }
                field(Blocked; Rec.Blocked) { }
            }
        }
    }

    actions
    {
        area(processing)
        {
            group(Process)
            {
                Caption = 'Process';
                action(Translations)
                {
                    ApplicationArea = All;
                    Caption = 'Translations';
                    Image = Translations;
                    RunObject = Page "NB BHT Translations";
                    RunPageLink = "Attribute ID" = field("Attribute ID"), "Value ID" = field(ID);
                    ToolTip = 'Opens translations.';
                }
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';
                actionref(Translations_Promoted; Translations)
                {
                }
            }
        }
    }

    trigger OnOpenPage()
    var
        AttributeID: Integer;
    begin
        if Rec.GetFilter("Attribute ID") <> '' then
            AttributeID := Rec.GetRangeMin("Attribute ID");
        if AttributeID <> 0 then begin
            Rec.FilterGroup(2);
            Rec.SetRange("Attribute ID", AttributeID);
            Rec.SetRange(Blocked, false);
            Rec.FilterGroup(0);
        end;
    end;
}

table 50113 "NB BHT Value X"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Attribute ID"; Integer) { }
        field(2; ID; Integer) { }
        field(3; Value; Text[250]) { }
    }

    keys
    {
        key(PK; "Attribute ID", ID) { Clustered = true; }
    }

    trigger OnInsert()
    begin
        DeleteTranslationsConditionally(xRec, Value);
    end;

    trigger OnModify()
    begin
        DeleteTranslationsConditionally(xRec, Value);
    end;

    procedure CallOwnXRec()
    begin
        DeleteTranslationsConditionally(xRec, Value);
    end;

    local procedure DeleteTranslationsConditionally(ItemAttributeValue: Record "NB BHT Value X"; NameToCheck: Text[250])
    var
        Log: Codeunit "NB BHT Log";
    begin
        Log.Put('xrec copy', Log.DescribeX(ItemAttributeValue));
    end;
}

table 50114 "NB BHT Other"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; ID; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; ID) { Clustered = true; }
    }

    trigger OnInsert()
    begin
        if Name = '' then
            Name := 'inserted';
    end;
}

report 50133 "NB BHT Sender LF"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "NB BHT Value")
        {
            DataItemTableView = sorting(Value) where(Blocked = const(false));

            trigger OnPreDataItem()
            begin
                Row.SetLoadFields(Value);
            end;

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "NB BHT Log";
            begin
                Log.Put('item', Log.Describe(Row));
                OnRowAfterGet(Row);
                CurrReport.Break();
            end;
        }
    }

    procedure CreateFrom(var R: Record "NB BHT Value")
    var
        Target: Report "NB BHT Target";
        Log: Codeunit "NB BHT Log";
    begin
        Log.Put('hand on', Log.Describe(R));
        R.SetRecFilter();
        Log.Put('after setrecfilter', Log.Describe(R));
        Target.SetTableView(R);
        Target.UseRequestPage(false);
        Target.RunModal();
    end;

    [IntegrationEvent(true, false)]
    local procedure OnRowAfterGet(R: Record "NB BHT Value")
    begin
    end;
}

report 50135 "NB BHT Sender Tmp"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "NB BHT Value")
        {
            DataItemTableView = sorting(Value) where(Blocked = const(false));
            UseTemporary = true;

            trigger OnPreDataItem()
            var
                V: Record "NB BHT Value";
            begin
                if V.FindSet() then
                    repeat
                        Row := V;
                        Row.Insert();
                    until V.Next() = 0;
            end;

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "NB BHT Log";
            begin
                Log.Put('item', Log.Describe(Row));
                OnRowAfterGet(Row);
                CurrReport.Break();
            end;
        }
    }

    procedure CreateFrom(var R: Record "NB BHT Value")
    var
        Target: Report "NB BHT Target";
        Log: Codeunit "NB BHT Log";
    begin
        Log.Put('hand on', Log.Describe(R));
        R.SetRecFilter();
        Log.Put('after setrecfilter', Log.Describe(R));
        Target.SetTableView(R);
        Target.UseRequestPage(false);
        Target.RunModal();
    end;

    [IntegrationEvent(true, false)]
    local procedure OnRowAfterGet(R: Record "NB BHT Value")
    begin
    end;
}

codeunit 50134 "NB BHT Sub LF"
{
    [EventSubscriber(ObjectType::Report, Report::"NB BHT Sender LF", 'OnRowAfterGet', '', true, false)]
    local procedure OnRow(R: Record "NB BHT Value"; sender: Report "NB BHT Sender LF")
    var
        Log: Codeunit "NB BHT Log";
    begin
        if R."Attribute ID" <> 1 then
            exit;
        sender.CreateFrom(R);
        Log.Put('subscriber after', Log.Describe(R));
    end;
}

codeunit 50136 "NB BHT Sub Tmp"
{
    [EventSubscriber(ObjectType::Report, Report::"NB BHT Sender Tmp", 'OnRowAfterGet', '', true, false)]
    local procedure OnRow(R: Record "NB BHT Value"; sender: Report "NB BHT Sender Tmp")
    var
        Log: Codeunit "NB BHT Log";
    begin
        if R."Attribute ID" <> 1 then
            exit;
        sender.CreateFrom(R);
        Log.Put('subscriber after', Log.Describe(R));
    end;
}

codeunit 50115 "NB BHT Seed"
{
    procedure Setup(NewMode: Text; Used: Boolean)
    var
        Log: Codeunit "NB BHT Log";
        V: Record "NB BHT Value";
        M: Record "NB BHT Map";
        A: Record "NB BHT Attr";
    begin
        Log.Reset(NewMode);
        V.DeleteAll();
        M.DeleteAll();
        A.DeleteAll();
        AddValue(1, 1, 'alpha');
        AddValue(1, 2, 'beta');
        AddValue(1, 3, 'gamma');
        AddValue(2, 1, 'delta');
        A.ID := 1;
        A.Name := 'First';
        A.Insert();
        if Used then begin
            M."Attribute ID" := 1;
            M."Value ID" := 1;
            M.Insert();
        end;
    end;

    local procedure AddValue(Attr: Integer; NewId: Integer; NewValue: Text[250])
    var
        V: Record "NB BHT Value";
    begin
        V."Attribute ID" := Attr;
        V.ID := NewId;
        V.Value := NewValue;
        V.Insert(false);
    end;

    procedure WriteGap(Kind: Integer)
    var
        A: Record "NB BHT Attr";
        M: Record "NB BHT Map";
        V: Record "NB BHT Value";
        O: Record "NB BHT Other";
    begin
        case Kind of
            1:
                begin
                    M."Attribute ID" := 9;
                    M."Value ID" := 9;
                    M.Insert();
                end;
            2:
                begin
                    V."Attribute ID" := 2;
                    V.ID := 2;
                    V.Value := 'epsilon';
                    V.Insert(false);
                end;
            3:
                begin
                    M."Attribute ID" := 9;
                    M."Value ID" := 9;
                    M.Insert();
                    M."Value ID" := 10;
                    M.Insert();
                end;
            4:
                begin
                    M."Attribute ID" := 9;
                    M."Value ID" := 9;
                    M.Insert();
                    M.Modify();
                end;
            5:
                begin
                    V.Get(2, 1);
                    V.Value := 'changed';
                    V.Modify();
                end;
            6:
                begin
                    V.Get(2, 1);
                    V.Delete();
                end;
            7:
                A.ModifyAll(Name, 'Second');
            8:
                begin
                    V.Get(1, 1);
                    V.Value := 'changed';
                    V.Modify();
                end;
            9:
                begin
                    V."Attribute ID" := 1;
                    V.ID := 9;
                    V.Value := 'epsilon';
                    V.Insert(false);
                end;
            10:
                begin
                    O.ID := 9;
                    O.Insert(true);
                end;
        end;
    end;
}
