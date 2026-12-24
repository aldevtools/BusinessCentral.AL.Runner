// What OnInsert or an OnBeforeInsertEvent subscriber does with Rec before Rec.Modify or Rec.Rename, and whether
// BC raises the SystemId error (BC 28.5, the SidTriggerActs_* cells of corpus PR 2555, not yet pinned).
table 50118 "LT XN7T Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Code[20]) { }
        field(2; Val; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    trigger OnInsert()
    var
        State: Codeunit "LT XN7T State";
        Src: Record "LT XN7T Row";
        Ref: RecordRef;
    begin
        if State.Place() = 'Called' then begin
            State.Run(Rec);
            exit;
        end;
        if State.Place() <> 'Trigger' then
            exit;
        State.Disarm();
        State.Note('in');
        case State.Act() of
            'None':
                begin
                end;
            'SetRecFilter':
                begin
                    Rec.SetRecFilter();
                end;
            'Reset':
                begin
                    Rec.Reset();
                end;
            'SetCurrentKey':
                begin
                    Rec.SetCurrentKey(Val);
                end;
            'RenameIf':
                begin
                    if Rec.Rename('R2') then;
                end;
            'RenameRaw':
                begin
                    Rec.Rename('R2');
                end;
            'DeleteIf':
                begin
                    if Rec.Delete() then;
                end;
            'DeleteRaw':
                begin
                    Rec.Delete();
                end;
            'DeleteTrueIf':
                begin
                    if Rec.Delete(true) then;
                end;
            'SetRange':
                begin
                    Rec.SetRange(K, 'OUT');
                end;
            'FindNone':
                begin
                    Rec.SetRange(K, 'NONE');
 if Rec.FindFirst() then;
                end;
            'FindOther':
                begin
                    Rec.SetRange(K, 'OTH');
 if Rec.FindFirst() then;
 Rec.K := 'NEW';
                end;
            'AsgSrc':
                begin
                    Src.Get('OTH');
 Rec := Src;
 Rec.K := 'NEW';
                end;
            'AsgSrcSid':
                begin
                    Src.Get('OTH');
 Rec := Src;
 Rec.K := 'NEW';
 Rec.SystemId := CreateGuid();
                end;
            'AsgSrcKey':
                begin
                    Src.Get('OTH');
 Rec := Src;
                end;
            'AsgFresh':
                begin
                    Src.K := 'NEW';
 Rec := Src;
                end;
            'AsgFreshSid':
                begin
                    Src.K := 'NEW';
 Src.SystemId := CreateGuid();
 Rec := Src;
                end;
            'CopySrc':
                begin
                    Src.Get('OTH');
 Rec.Copy(Src);
 Rec.K := 'NEW';
                end;
            'TfSrc':
                begin
                    Src.Get('OTH');
 Rec.TransferFields(Src);
 Rec.K := 'NEW';
                end;
            'TfSrcNoKey':
                begin
                    Src.Get('OTH');
 Rec.TransferFields(Src, false);
                end;
            'TfFresh':
                begin
                    Src.K := 'NEW';
 Rec.TransferFields(Src);
                end;
            'RefSet':
                begin
                    Src.Get('OTH');
 Ref.GetTable(Src);
 Ref.SetTable(Rec);
 Rec.K := 'NEW';
                end;
            'GetNewSid':
                begin
                    Rec.Get('OTH');
 Rec.K := 'NEW';
 Rec.SystemId := CreateGuid();
                end;
            'PSidOther':
                begin
                    Src.Get('OTH');
 Rec.SystemId := Src.SystemId;
                end;
            'PSidNew':
                begin
                    Rec.SystemId := CreateGuid();
                end;
            'RenameExisting':
                begin
                    Rec.Rename('OTH');
                end;
            'RenameExistingIf':
                begin
                    if Rec.Rename('OTH') then;
                end;
            'RenameSameKey':
                begin
                    Rec.Rename('NEW');
                end;
        end;
        State.Note('acted');
        Rec.Val := 'mod';
        Rec.Modify();
        State.Note('modified ' + Rec.K);
    end;

    trigger OnRename()
    var
        State: Codeunit "LT XN7T State";
    begin
        State.Note('OnRename ' + Rec.K);
    end;

    trigger OnModify()
    var
        State: Codeunit "LT XN7T State";
    begin
        State.Note('OnModify ' + Rec.K);
    end;
}

codeunit 50119 "LT XN7T Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"LT XN7T Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure BeforeInsert(var Rec: Record "LT XN7T Row")
    var
        State: Codeunit "LT XN7T State";
    begin
        case State.Place() of
            'SubscriberCalled':
                State.Run(Rec);
            'Subscriber':
                begin
                    State.Disarm();
                    State.Note('in');
                    case State.Act() of
                        'RenameRaw':
                            Rec.Rename('R2');
                        'RenameIf':
                            if Rec.Rename('R2') then;
                    end;
                    State.Note('acted');
                end;
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT XN7T Row", 'OnBeforeRenameEvent', '', false, false)]
    local procedure BeforeRename(var Rec: Record "LT XN7T Row")
    var
        State: Codeunit "LT XN7T State";
    begin
        State.Note('OnBeforeRenameEvent ' + Rec.K);
    end;
}

codeunit 50120 "LT XN7T State"
{
    SingleInstance = true;

    var
        Where: Text;
        Current: Text;
        Log: Text;

    procedure Arm(P: Text; A: Text)
    begin
        Where := P;
        Current := A;
        Log := '';
    end;

    procedure Disarm()
    begin
        Where := '';
    end;

    procedure Place(): Text
    begin
        exit(Where);
    end;

    procedure Act(): Text
    begin
        exit(Current);
    end;

    procedure Run(var Rec: Record "LT XN7T Row")
    begin
        Where := '';
        Note('in');
        case Current of
            'RenameRaw':
                Rec.Rename('R2');
            'RenameIf':
                if Rec.Rename('R2') then;
            'RenameExisting':
                Rec.Rename('OTH');
            'RenameExistingIf':
                if Rec.Rename('OTH') then;
            'RenameSameKey':
                Rec.Rename('NEW');
            'GetNewSid':
                begin
                    Rec.Get('OTH');
                    Rec.K := 'NEW';
                    Rec.SystemId := CreateGuid();
                end;
            'GetInit':
                begin
                    Rec.Get('OTH');
                    Rec.K := 'NEW';
                    Rec.Init();
                end;
            'GetNewSidRename':
                begin
                    Rec.Get('OTH');
                    Rec.K := 'NEW';
                    Rec.SystemId := CreateGuid();
                    Rec.Rename('R2');
                end;
        end;
        Note('acted');
        Rec.Val := 'mod';
        if Current = 'GetNewSid' then
            Rec.Modify(true)
        else
            Rec.Modify();
        Note('modified ' + Rec.K);
    end;

    procedure Note(T: Text)
    begin
        Log += T + ',';
    end;

    procedure Take(): Text
    begin
        exit(Log);
    end;
}

page 50118 "LT XN7T List"
{
    PageType = List;
    SourceTable = "LT XN7T Row";
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = Lists;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(K; Rec.K) { ApplicationArea = All; }
                field(Val; Rec.Val) { ApplicationArea = All; }
            }
        }
    }
}

page 50119 "LT XN7T Card"
{
    PageType = Card;
    SourceTable = "LT XN7T Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(K; Rec.K) { ApplicationArea = All; }
            field(Val; Rec.Val) { ApplicationArea = All; }
        }
    }
}

codeunit 50121 "LT XN7T Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        State: Codeunit "LT XN7T State";

    local procedure Seed()
    var
        Row: Record "LT XN7T Row";
    begin
        State.Arm('', '');
        ClearLastError();
        Row.DeleteAll();
        Row.Init();
        Row.K := 'OTH';
        Row.Insert();
        Row.Init();
        Row.K := 'OUT';
        Clear(Row.SystemId);
        Row.Insert();
        Commit();
    end;

    local procedure Observe(WantError: Text; WantLog: Text)
    var
        Got: Text;
    begin
        Got := GetLastErrorText() + ' | ' + State.Take();
        State.Arm('', '');
        if Got <> WantError + ' | ' + WantLog then
            Error('got %1', Got);
    end;

    [Test]
    procedure SidTriggerActs_Get_None()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'None');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_SetRecFilter()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'SetRecFilter');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_Reset()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'Reset');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_SetCurrentKey()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'SetCurrentKey');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_RenameIf()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'RenameIf');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''R2''', 'in,OnBeforeRenameEvent R2,OnRename R2,');
    end;

    [Test]
    procedure SidTriggerActs_Get_RenameRaw()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'RenameRaw');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''R2''', 'in,OnBeforeRenameEvent R2,OnRename R2,');
    end;

    [Test]
    procedure SidTriggerActs_Get_DeleteIf()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'DeleteIf');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_DeleteRaw()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'DeleteRaw');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('The LT XN7T Row does not exist. Identification fields and values: K=''NEW''', 'in,');
    end;

    [Test]
    procedure SidTriggerActs_Get_DeleteTrueIf()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'DeleteTrueIf');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_SetRange()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'SetRange');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_FindNone()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'FindNone');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_FindOther()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'FindOther');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('The LT XN7T Row does not exist. Identification fields and values: K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_AsgSrc()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'AsgSrc');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('The LT XN7T Row does not exist. Identification fields and values: K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_AsgSrcSid()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'AsgSrcSid');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_TfSrc()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'TfSrc');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_TfSrcNoKey()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'TfSrcNoKey');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_TfFresh()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'TfFresh');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('The LT XN7T Row does not exist. Identification fields and values: K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_RefSet()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'RefSet');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('The LT XN7T Row does not exist. Identification fields and values: K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Get_GetNewSid()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'GetNewSid');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Fresh_None()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.K := 'NEW';
            State.Arm('Trigger', 'None');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('The LT XN7T Row does not exist. Identification fields and values: K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Fresh_AsgSrcSid()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.K := 'NEW';
            State.Arm('Trigger', 'AsgSrcSid');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_Fresh_GetNewSid()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.K := 'NEW';
            State.Arm('Trigger', 'GetNewSid');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_PageStood_None()
    var
        List: TestPage "LT XN7T List";
    begin
        Seed();
        asserterror begin
            List.OpenEdit();
            List.GoToKey('OUT');
            List.New();
            List.K.SetValue('NEW');
            List.Val.SetValue('buf');
            State.Arm('Trigger', 'None');
            List.First();
            Error('NOERR');
        end;
        Observe('The LT XN7T Row does not exist. Identification fields and values: K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_PageOpenNew_None()
    var
        List: TestPage "LT XN7T List";
    begin
        Seed();
        asserterror begin
            List.OpenNew();
            List.K.SetValue('NEW');
            List.Val.SetValue('buf');
            State.Arm('Trigger', 'None');
            List.Close();
            Error('NOERR');
        end;
        Observe('The LT XN7T Row does not exist. Identification fields and values: K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_CardStood_None()
    var
        Card: TestPage "LT XN7T Card";
    begin
        Seed();
        asserterror begin
            Card.OpenEdit();
            Card.GoToKey('OUT');
            Card.New();
            Card.K.SetValue('NEW');
            Card.Val.SetValue('buf');
            State.Arm('Trigger', 'None');
            Card.Close();
            Error('NOERR');
        end;
        Observe('NOERR', 'OnModify NEW,');
    end;

    [Test]
    procedure SidTriggerActs_PageStood_PSidOther()
    var
        List: TestPage "LT XN7T List";
    begin
        Seed();
        asserterror begin
            List.OpenEdit();
            List.GoToKey('OUT');
            List.New();
            List.K.SetValue('NEW');
            List.Val.SetValue('buf');
            State.Arm('Trigger', 'PSidOther');
            List.First();
            Error('NOERR');
        end;
        Observe('The LT XN7T Row does not exist. Identification fields and values: K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_PageOpenNew_PSidOther()
    var
        List: TestPage "LT XN7T List";
    begin
        Seed();
        asserterror begin
            List.OpenNew();
            List.K.SetValue('NEW');
            List.Val.SetValue('buf');
            State.Arm('Trigger', 'PSidOther');
            List.Close();
            Error('NOERR');
        end;
        Observe('The LT XN7T Row does not exist. Identification fields and values: K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_CardStood_PSidOther()
    var
        Card: TestPage "LT XN7T Card";
    begin
        Seed();
        asserterror begin
            Card.OpenEdit();
            Card.GoToKey('OUT');
            Card.New();
            Card.K.SetValue('NEW');
            Card.Val.SetValue('buf');
            State.Arm('Trigger', 'PSidOther');
            Card.Close();
            Error('NOERR');
        end;
        Observe('NOERR', 'OnModify NEW,');
    end;

    [Test]
    procedure SidTriggerActs_PageStood_PSidNew()
    var
        List: TestPage "LT XN7T List";
    begin
        Seed();
        asserterror begin
            List.OpenEdit();
            List.GoToKey('OUT');
            List.New();
            List.K.SetValue('NEW');
            List.Val.SetValue('buf');
            State.Arm('Trigger', 'PSidNew');
            List.First();
            Error('NOERR');
        end;
        Observe('The LT XN7T Row does not exist. Identification fields and values: K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_PageOpenNew_PSidNew()
    var
        List: TestPage "LT XN7T List";
    begin
        Seed();
        asserterror begin
            List.OpenNew();
            List.K.SetValue('NEW');
            List.Val.SetValue('buf');
            State.Arm('Trigger', 'PSidNew');
            List.Close();
            Error('NOERR');
        end;
        Observe('The LT XN7T Row does not exist. Identification fields and values: K=''NEW''', 'in,acted,');
    end;

    [Test]
    procedure SidTriggerActs_CardStood_PSidNew()
    var
        Card: TestPage "LT XN7T Card";
    begin
        Seed();
        asserterror begin
            Card.OpenEdit();
            Card.GoToKey('OUT');
            Card.New();
            Card.K.SetValue('NEW');
            Card.Val.SetValue('buf');
            State.Arm('Trigger', 'PSidNew');
            Card.Close();
            Error('NOERR');
        end;
        Observe('NOERR', 'OnModify NEW,');
    end;

    [Test]
    procedure SidTriggerActs_Subscriber_RenameRaw()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Subscriber', 'RenameRaw');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''R2''', 'in,OnBeforeRenameEvent R2,OnRename R2,');
    end;

    [Test]
    procedure SidTriggerActs_Subscriber_RenameIf()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Subscriber', 'RenameIf');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''R2''', 'in,OnBeforeRenameEvent R2,OnRename R2,');
    end;

    [Test]
    procedure SidTriggerActs_Get_RenameExisting()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'RenameExisting');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''OTH''', 'in,OnBeforeRenameEvent OTH,OnRename OTH,');
    end;

    [Test]
    procedure SidTriggerActs_Get_RenameExistingIf()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'RenameExistingIf');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''OTH''', 'in,OnBeforeRenameEvent OTH,OnRename OTH,');
    end;

    [Test]
    procedure SidTriggerActs_Get_RenameSameKey()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Trigger', 'RenameSameKey');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,OnBeforeRenameEvent NEW,OnRename NEW,');
    end;

    [Test]
    procedure SidTriggerActs_CalledGet_RenameRaw()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('Called', 'RenameRaw');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''R2''', 'in,OnBeforeRenameEvent R2,OnRename R2,');
    end;

    [Test]
    procedure SidTriggerActs_SubscriberCalledGet_RenameRaw()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.Get('OUT');
            Row.K := 'NEW';
            State.Arm('SubscriberCalled', 'RenameRaw');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''R2''', 'in,OnBeforeRenameEvent R2,OnRename R2,');
    end;

    [Test]
    procedure SidTriggerActs_CalledFresh_GetNewSid()
    var
        Row: Record "LT XN7T Row";
    begin
        Seed();
        asserterror begin
            Row.K := 'NEW';
            State.Arm('Called', 'GetNewSid');
            Row.Insert(true);
            Error('NOERR');
        end;
        Observe('You cannot change the value of the SystemId field.\\Table: LT XN7T Row\\Identification fields and values:\K=''NEW''', 'in,acted,OnModify NEW,');
    end;
}
