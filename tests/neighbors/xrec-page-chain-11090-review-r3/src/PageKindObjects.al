// A filter and a key written through Rec or xRec in page code, read through the other one: the kinds of page code that
// review round 5 of al-runner PR 11105 named. Expected values: BC of the 28 series, minor 5 (the same cells are in "XPV Tests", corpus PR 2490).
codeunit 52330 "NB3 PK Log"
{
    SingleInstance = true;

    var
        Lines: TextBuilder;
        Mode: Text;
        Done: Boolean;
        Last: Text;
        Split: Text;
        AfterWrite: Text;

    procedure Add(Line: Text)
    begin
        Lines.Append(Line + ' ');
    end;

    procedure S(F: Text; K: Text) R: Text
    begin
        R := F;
        if K <> 'Code' then
            R += '#' + K;
    end;

    procedure Add2(Tag: Text; X: Text; R: Text)
    var
        State: Text;
    begin
        if X = R then
            State := R
        else
            State := 'x=' + X + ';r=' + R;
        if State = Last then
            Add(Tag)
        else
            Add(Tag + '{' + State + '}');
        Last := State;
        if (X <> R) and (Split = '') then
            Split := Tag;
        if Tag.EndsWith('w') then
            AfterWrite := State;
    end;

    procedure Check(Written: Text; Final: Text)
    begin
        if not Done then
            Error('the place did not run: %1', Lines.ToText());
        if (Split <> '') or (AfterWrite <> Written) or (Last <> Final) then
            Error('two views at [%1], after the write [%2] (BC [%3]), at the end [%4] (BC [%5])', Split, AfterWrite, Written, Last, Final);
    end;

    procedure Dump(): Text
    begin
        exit(Lines.ToText());
    end;

    procedure Reset()
    begin
        Lines.Clear();
        Mode := '';
        Done := false;
        Last := '-';
        Split := '';
        AfterWrite := '';
    end;

    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure Hit(Place: Text): Boolean
    begin
        if Done or (Mode = '') then
            exit(false);
        if Mode.Split(':').Get(2) <> Place then
            exit(false);
        Done := true;
        exit(true);
    end;

    procedure Act(): Text
    begin
        exit(Mode.Split(':').Get(3) + ':' + Mode.Split(':').Get(4));
    end;
}

codeunit 52331 "NB3 PK Worker"
{
    trigger OnRun()
    var
        Results: Dictionary of [Text, Text];
    begin
        if Page.GetBackgroundParameters().Get('mode') = 'fail' then
            Error('NB3 PK worker failed');
        Results.Add('r', 'done');
        Page.SetBackgroundTaskResult(Results);
    end;
}

table 52332 "NB3 PK Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "NB3 PK Pick";

    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; K; Text[50]) { }
        field(4; Ref; Code[20]) { TableRelation = "NB3 PK Row".Code; ValidateTableRelation = false; }
    }
    keys
    {
        key(PK; Code) { Clustered = true; }
        key(K2; K) { }
    }
}

page 52333 "NB3 PK Pick"
{
    PageType = List;
    SourceTable = "NB3 PK Row";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
        }
    }
}

page 52334 "NB3 PK Card A"
{
    PageType = Card;
    SourceTable = "NB3 PK Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code)
                {
                    ApplicationArea = All;
                }
                field(KF; Rec.K)
                {
                    ApplicationArea = All;
                }
                field(Nm; Rec.Name)
                {
                    ApplicationArea = All;
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
        }
    }

    trigger OnInit()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('IN', XS, RS);
        if Log.Hit('IN') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('INw', XS, RS);
        end;
    end;
    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('OO', XS, RS);
    end;
    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('FR', XS, RS);
        if Log.Hit('FR') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('FRw', XS, RS);
        end;
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('NX', XS, RS);
        if Log.Hit('NX') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('NXw', XS, RS);
        end;
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('GR', XS, RS);
    end;
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('CR', XS, RS);
    end;
    trigger OnClosePage()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('CL', XS, RS);
    end;
}
page 52335 "NB3 PK List A"
{
    PageType = List;
    SourceTable = "NB3 PK Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(CodeF; Rec.Code)
                {
                    ApplicationArea = All;
                }
                field(KF; Rec.K)
                {
                    ApplicationArea = All;
                }
                field(Nm; Rec.Name)
                {
                    ApplicationArea = All;
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
        }
    }

    trigger OnInit()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('IN', XS, RS);
        if Log.Hit('IN') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('INw', XS, RS);
        end;
    end;
    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('OO', XS, RS);
    end;
    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('FR', XS, RS);
        if Log.Hit('FR') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('FRw', XS, RS);
        end;
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('NX', XS, RS);
        if Log.Hit('NX') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('NXw', XS, RS);
        end;
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('GR', XS, RS);
    end;
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('CR', XS, RS);
    end;
    trigger OnClosePage()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('CL', XS, RS);
    end;
}
page 52336 "NB3 PK Card B"
{
    PageType = Card;
    SourceTable = "NB3 PK Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code)
                {
                    ApplicationArea = All;
                }
                field(KF; Rec.K)
                {
                    ApplicationArea = All;
                }
                field(Nm; Rec.Name)
                {
                    ApplicationArea = All;
                }
                field(RefF; Rec.Ref)
                {
                    ApplicationArea = All;

                    trigger OnAfterLookup(Selected: RecordRef)
                    var
                        Log: Codeunit "NB3 PK Log";
                        XS: Text;
                        RS: Text;
                    begin
                        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                        Log.Add2('AL', XS, RS);
                        if Log.Hit('AL') then begin
                            case Log.Act() of
                                'x:setrange':
                                    xRec.SetRange(K, 'K');
                                'x:setkey':
                                    xRec.SetCurrentKey(K);
                                'r:setrange':
                                    Rec.SetRange(K, 'K');
                                'r:setkey':
                                    Rec.SetCurrentKey(K);
                            end;
                            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                            Log.Add2('ALw', XS, RS);
                        end;
                    end;
                }
                field(ML; Rec.Name)
                {
                    ApplicationArea = All;
                }
                field(MA; Rec.Name)
                {
                    ApplicationArea = All;
                }
                field(MD; Rec.Name)
                {
                    ApplicationArea = All;
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(BgOk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Args: Dictionary of [Text, Text];
                    TaskId: Integer;
                begin
                    Args.Add('mode', 'ok');
                    CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"NB3 PK Worker", Args);
                end;
            }
            action(BgFail)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Args: Dictionary of [Text, Text];
                    TaskId: Integer;
                begin
                    Args.Add('mode', 'fail');
                    CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"NB3 PK Worker", Args);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('OO', XS, RS);
    end;
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('GR', XS, RS);
    end;
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('CR', XS, RS);
    end;
    trigger OnClosePage()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('CL', XS, RS);
    end;
    trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text])
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('BC', XS, RS);
        if Log.Hit('BC') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('BCw', XS, RS);
        end;
    end;
    trigger OnPageBackgroundTaskError(TaskId: Integer; ErrorCode: Text; ErrorText: Text; ErrorCallStack: Text; var IsHandled: Boolean)
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('BE', XS, RS);
        if Log.Hit('BE') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('BEw', XS, RS);
        end;
        IsHandled := true;
    end;
}
page 52337 "NB3 PK List B"
{
    PageType = List;
    SourceTable = "NB3 PK Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(CodeF; Rec.Code)
                {
                    ApplicationArea = All;
                }
                field(KF; Rec.K)
                {
                    ApplicationArea = All;
                }
                field(Nm; Rec.Name)
                {
                    ApplicationArea = All;
                }
                field(RefF; Rec.Ref)
                {
                    ApplicationArea = All;

                    trigger OnAfterLookup(Selected: RecordRef)
                    var
                        Log: Codeunit "NB3 PK Log";
                        XS: Text;
                        RS: Text;
                    begin
                        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                        Log.Add2('AL', XS, RS);
                        if Log.Hit('AL') then begin
                            case Log.Act() of
                                'x:setrange':
                                    xRec.SetRange(K, 'K');
                                'x:setkey':
                                    xRec.SetCurrentKey(K);
                                'r:setrange':
                                    Rec.SetRange(K, 'K');
                                'r:setkey':
                                    Rec.SetCurrentKey(K);
                            end;
                            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                            Log.Add2('ALw', XS, RS);
                        end;
                    end;
                }
                field(ML; Rec.Name)
                {
                    ApplicationArea = All;
                }
                field(MA; Rec.Name)
                {
                    ApplicationArea = All;
                }
                field(MD; Rec.Name)
                {
                    ApplicationArea = All;
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(BgOk)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Args: Dictionary of [Text, Text];
                    TaskId: Integer;
                begin
                    Args.Add('mode', 'ok');
                    CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"NB3 PK Worker", Args);
                end;
            }
            action(BgFail)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Args: Dictionary of [Text, Text];
                    TaskId: Integer;
                begin
                    Args.Add('mode', 'fail');
                    CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"NB3 PK Worker", Args);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('OO', XS, RS);
    end;
    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('GR', XS, RS);
    end;
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('CR', XS, RS);
    end;
    trigger OnClosePage()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('CL', XS, RS);
    end;
    trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text])
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('BC', XS, RS);
        if Log.Hit('BC') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('BCw', XS, RS);
        end;
    end;
    trigger OnPageBackgroundTaskError(TaskId: Integer; ErrorCode: Text; ErrorText: Text; ErrorCallStack: Text; var IsHandled: Boolean)
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('BE', XS, RS);
        if Log.Hit('BE') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('BEw', XS, RS);
        end;
        IsHandled := true;
    end;
}
pageextension 52338 "NB3 PK Card B Ext" extends "NB3 PK Card B"
{
    layout
    {
        addlast(General)
        {
                field(XVAc; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB3 PK Log";
                        XS: Text;
                        RS: Text;
                    begin
                        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                        Log.Add2('XVA', XS, RS);
                        if Log.Hit('XVA') then begin
                            case Log.Act() of
                                'x:setrange':
                                    xRec.SetRange(K, 'K');
                                'x:setkey':
                                    xRec.SetCurrentKey(K);
                                'r:setrange':
                                    Rec.SetRange(K, 'K');
                                'r:setkey':
                                    Rec.SetCurrentKey(K);
                            end;
                            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                            Log.Add2('XVAw', XS, RS);
                        end;
                    end;
                }
                field(XLUc; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    var
                        Log: Codeunit "NB3 PK Log";
                        XS: Text;
                        RS: Text;
                    begin
                        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                        Log.Add2('XLU', XS, RS);
                        if Log.Hit('XLU') then begin
                            case Log.Act() of
                                'x:setrange':
                                    xRec.SetRange(K, 'K');
                                'x:setkey':
                                    xRec.SetCurrentKey(K);
                                'r:setrange':
                                    Rec.SetRange(K, 'K');
                                'r:setkey':
                                    Rec.SetCurrentKey(K);
                            end;
                            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                            Log.Add2('XLUw', XS, RS);
                        end;
                        exit(false);
                    end;
                }
                field(XAEc; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnAssistEdit()
                    var
                        Log: Codeunit "NB3 PK Log";
                        XS: Text;
                        RS: Text;
                    begin
                        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                        Log.Add2('XAE', XS, RS);
                        if Log.Hit('XAE') then begin
                            case Log.Act() of
                                'x:setrange':
                                    xRec.SetRange(K, 'K');
                                'x:setkey':
                                    xRec.SetCurrentKey(K);
                                'r:setrange':
                                    Rec.SetRange(K, 'K');
                                'r:setkey':
                                    Rec.SetCurrentKey(K);
                            end;
                            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                            Log.Add2('XAEw', XS, RS);
                        end;
                    end;
                }
                field(XDDc; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    var
                        Log: Codeunit "NB3 PK Log";
                        XS: Text;
                        RS: Text;
                    begin
                        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                        Log.Add2('XDD', XS, RS);
                        if Log.Hit('XDD') then begin
                            case Log.Act() of
                                'x:setrange':
                                    xRec.SetRange(K, 'K');
                                'x:setkey':
                                    xRec.SetCurrentKey(K);
                                'r:setrange':
                                    Rec.SetRange(K, 'K');
                                'r:setkey':
                                    Rec.SetCurrentKey(K);
                            end;
                            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                            Log.Add2('XDDw', XS, RS);
                        end;
                    end;
                }
                field(XRef; Rec.Ref)
                {
                    ApplicationArea = All;

                    trigger OnAfterLookup(Selected: RecordRef)
                    var
                        Log: Codeunit "NB3 PK Log";
                        XS: Text;
                        RS: Text;
                    begin
                        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                        Log.Add2('XAL', XS, RS);
                        if Log.Hit('XAL') then begin
                            case Log.Act() of
                                'x:setrange':
                                    xRec.SetRange(K, 'K');
                                'x:setkey':
                                    xRec.SetCurrentKey(K);
                                'r:setrange':
                                    Rec.SetRange(K, 'K');
                                'r:setkey':
                                    Rec.SetCurrentKey(K);
                            end;
                            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                            Log.Add2('XALw', XS, RS);
                        end;
                    end;
                }
        }
        modify(Nm)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB3 PK Log";
                XS: Text;
                RS: Text;
            begin
                XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                Log.Add2('XBV', XS, RS);
                if Log.Hit('XBV') then begin
                    case Log.Act() of
                        'x:setrange':
                            xRec.SetRange(K, 'K');
                        'x:setkey':
                            xRec.SetCurrentKey(K);
                        'r:setrange':
                            Rec.SetRange(K, 'K');
                        'r:setkey':
                            Rec.SetCurrentKey(K);
                    end;
                    XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                    RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                    Log.Add2('XBVw', XS, RS);
                end;
            end;
            trigger OnAfterValidate()
            var
                Log: Codeunit "NB3 PK Log";
                XS: Text;
                RS: Text;
            begin
                XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                Log.Add2('XAV', XS, RS);
                if Log.Hit('XAV') then begin
                    case Log.Act() of
                        'x:setrange':
                            xRec.SetRange(K, 'K');
                        'x:setkey':
                            xRec.SetCurrentKey(K);
                        'r:setrange':
                            Rec.SetRange(K, 'K');
                        'r:setkey':
                            Rec.SetCurrentKey(K);
                    end;
                    XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                    RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                    Log.Add2('XAVw', XS, RS);
                end;
            end;
        }
        modify(ML)
        {
            trigger OnLookup(var Text: Text): Boolean
            var
                Log: Codeunit "NB3 PK Log";
                XS: Text;
                RS: Text;
            begin
                XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                Log.Add2('XML', XS, RS);
                if Log.Hit('XML') then begin
                    case Log.Act() of
                        'x:setrange':
                            xRec.SetRange(K, 'K');
                        'x:setkey':
                            xRec.SetCurrentKey(K);
                        'r:setrange':
                            Rec.SetRange(K, 'K');
                        'r:setkey':
                            Rec.SetCurrentKey(K);
                    end;
                    XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                    RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                    Log.Add2('XMLw', XS, RS);
                end;
                exit(false);
            end;
        }
        modify(MA)
        {
            trigger OnAssistEdit()
            var
                Log: Codeunit "NB3 PK Log";
                XS: Text;
                RS: Text;
            begin
                XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                Log.Add2('XMA', XS, RS);
                if Log.Hit('XMA') then begin
                    case Log.Act() of
                        'x:setrange':
                            xRec.SetRange(K, 'K');
                        'x:setkey':
                            xRec.SetCurrentKey(K);
                        'r:setrange':
                            Rec.SetRange(K, 'K');
                        'r:setkey':
                            Rec.SetCurrentKey(K);
                    end;
                    XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                    RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                    Log.Add2('XMAw', XS, RS);
                end;
            end;
        }
        modify(MD)
        {
            trigger OnDrillDown()
            var
                Log: Codeunit "NB3 PK Log";
                XS: Text;
                RS: Text;
            begin
                XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                Log.Add2('XMD', XS, RS);
                if Log.Hit('XMD') then begin
                    case Log.Act() of
                        'x:setrange':
                            xRec.SetRange(K, 'K');
                        'x:setkey':
                            xRec.SetCurrentKey(K);
                        'r:setrange':
                            Rec.SetRange(K, 'K');
                        'r:setkey':
                            Rec.SetCurrentKey(K);
                    end;
                    XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                    RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                    Log.Add2('XMDw', XS, RS);
                end;
            end;
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XGR', XS, RS);
        if Log.Hit('XGR') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XGRw', XS, RS);
        end;
    end;
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XCR', XS, RS);
        if Log.Hit('XCR') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XCRw', XS, RS);
        end;
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XNR', XS, RS);
        if Log.Hit('XNR') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XNRw', XS, RS);
        end;
    end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XIR', XS, RS);
        if Log.Hit('XIR') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XIRw', XS, RS);
        end;
        exit(true);
    end;
    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XMR', XS, RS);
        if Log.Hit('XMR') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XMRw', XS, RS);
        end;
        exit(true);
    end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XQC', XS, RS);
        if Log.Hit('XQC') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XQCw', XS, RS);
        end;
        exit(true);
    end;
    trigger OnClosePage()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XCL', XS, RS);
        if Log.Hit('XCL') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XCLw', XS, RS);
        end;
    end;
    trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text])
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XBC', XS, RS);
        if Log.Hit('XBC') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XBCw', XS, RS);
        end;
    end;
    trigger OnPageBackgroundTaskError(TaskId: Integer; ErrorCode: Text; ErrorText: Text; ErrorCallStack: Text; var IsHandled: Boolean)
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XBE', XS, RS);
        if Log.Hit('XBE') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XBEw', XS, RS);
        end;
        IsHandled := true;
    end;
}
pageextension 52339 "NB3 PK List B Ext" extends "NB3 PK List B"
{
    layout
    {
        addlast(Lines)
        {
                field(XVAc; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB3 PK Log";
                        XS: Text;
                        RS: Text;
                    begin
                        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                        Log.Add2('XVA', XS, RS);
                        if Log.Hit('XVA') then begin
                            case Log.Act() of
                                'x:setrange':
                                    xRec.SetRange(K, 'K');
                                'x:setkey':
                                    xRec.SetCurrentKey(K);
                                'r:setrange':
                                    Rec.SetRange(K, 'K');
                                'r:setkey':
                                    Rec.SetCurrentKey(K);
                            end;
                            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                            Log.Add2('XVAw', XS, RS);
                        end;
                    end;
                }
                field(XLUc; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    var
                        Log: Codeunit "NB3 PK Log";
                        XS: Text;
                        RS: Text;
                    begin
                        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                        Log.Add2('XLU', XS, RS);
                        if Log.Hit('XLU') then begin
                            case Log.Act() of
                                'x:setrange':
                                    xRec.SetRange(K, 'K');
                                'x:setkey':
                                    xRec.SetCurrentKey(K);
                                'r:setrange':
                                    Rec.SetRange(K, 'K');
                                'r:setkey':
                                    Rec.SetCurrentKey(K);
                            end;
                            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                            Log.Add2('XLUw', XS, RS);
                        end;
                        exit(false);
                    end;
                }
                field(XAEc; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnAssistEdit()
                    var
                        Log: Codeunit "NB3 PK Log";
                        XS: Text;
                        RS: Text;
                    begin
                        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                        Log.Add2('XAE', XS, RS);
                        if Log.Hit('XAE') then begin
                            case Log.Act() of
                                'x:setrange':
                                    xRec.SetRange(K, 'K');
                                'x:setkey':
                                    xRec.SetCurrentKey(K);
                                'r:setrange':
                                    Rec.SetRange(K, 'K');
                                'r:setkey':
                                    Rec.SetCurrentKey(K);
                            end;
                            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                            Log.Add2('XAEw', XS, RS);
                        end;
                    end;
                }
                field(XDDc; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    var
                        Log: Codeunit "NB3 PK Log";
                        XS: Text;
                        RS: Text;
                    begin
                        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                        Log.Add2('XDD', XS, RS);
                        if Log.Hit('XDD') then begin
                            case Log.Act() of
                                'x:setrange':
                                    xRec.SetRange(K, 'K');
                                'x:setkey':
                                    xRec.SetCurrentKey(K);
                                'r:setrange':
                                    Rec.SetRange(K, 'K');
                                'r:setkey':
                                    Rec.SetCurrentKey(K);
                            end;
                            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                            Log.Add2('XDDw', XS, RS);
                        end;
                    end;
                }
                field(XRef; Rec.Ref)
                {
                    ApplicationArea = All;

                    trigger OnAfterLookup(Selected: RecordRef)
                    var
                        Log: Codeunit "NB3 PK Log";
                        XS: Text;
                        RS: Text;
                    begin
                        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                        Log.Add2('XAL', XS, RS);
                        if Log.Hit('XAL') then begin
                            case Log.Act() of
                                'x:setrange':
                                    xRec.SetRange(K, 'K');
                                'x:setkey':
                                    xRec.SetCurrentKey(K);
                                'r:setrange':
                                    Rec.SetRange(K, 'K');
                                'r:setkey':
                                    Rec.SetCurrentKey(K);
                            end;
                            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                            Log.Add2('XALw', XS, RS);
                        end;
                    end;
                }
        }
        modify(Nm)
        {
            trigger OnBeforeValidate()
            var
                Log: Codeunit "NB3 PK Log";
                XS: Text;
                RS: Text;
            begin
                XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                Log.Add2('XBV', XS, RS);
                if Log.Hit('XBV') then begin
                    case Log.Act() of
                        'x:setrange':
                            xRec.SetRange(K, 'K');
                        'x:setkey':
                            xRec.SetCurrentKey(K);
                        'r:setrange':
                            Rec.SetRange(K, 'K');
                        'r:setkey':
                            Rec.SetCurrentKey(K);
                    end;
                    XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                    RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                    Log.Add2('XBVw', XS, RS);
                end;
            end;
            trigger OnAfterValidate()
            var
                Log: Codeunit "NB3 PK Log";
                XS: Text;
                RS: Text;
            begin
                XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                Log.Add2('XAV', XS, RS);
                if Log.Hit('XAV') then begin
                    case Log.Act() of
                        'x:setrange':
                            xRec.SetRange(K, 'K');
                        'x:setkey':
                            xRec.SetCurrentKey(K);
                        'r:setrange':
                            Rec.SetRange(K, 'K');
                        'r:setkey':
                            Rec.SetCurrentKey(K);
                    end;
                    XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                    RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                    Log.Add2('XAVw', XS, RS);
                end;
            end;
        }
        modify(ML)
        {
            trigger OnLookup(var Text: Text): Boolean
            var
                Log: Codeunit "NB3 PK Log";
                XS: Text;
                RS: Text;
            begin
                XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                Log.Add2('XML', XS, RS);
                if Log.Hit('XML') then begin
                    case Log.Act() of
                        'x:setrange':
                            xRec.SetRange(K, 'K');
                        'x:setkey':
                            xRec.SetCurrentKey(K);
                        'r:setrange':
                            Rec.SetRange(K, 'K');
                        'r:setkey':
                            Rec.SetCurrentKey(K);
                    end;
                    XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                    RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                    Log.Add2('XMLw', XS, RS);
                end;
                exit(false);
            end;
        }
        modify(MA)
        {
            trigger OnAssistEdit()
            var
                Log: Codeunit "NB3 PK Log";
                XS: Text;
                RS: Text;
            begin
                XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                Log.Add2('XMA', XS, RS);
                if Log.Hit('XMA') then begin
                    case Log.Act() of
                        'x:setrange':
                            xRec.SetRange(K, 'K');
                        'x:setkey':
                            xRec.SetCurrentKey(K);
                        'r:setrange':
                            Rec.SetRange(K, 'K');
                        'r:setkey':
                            Rec.SetCurrentKey(K);
                    end;
                    XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                    RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                    Log.Add2('XMAw', XS, RS);
                end;
            end;
        }
        modify(MD)
        {
            trigger OnDrillDown()
            var
                Log: Codeunit "NB3 PK Log";
                XS: Text;
                RS: Text;
            begin
                XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                Log.Add2('XMD', XS, RS);
                if Log.Hit('XMD') then begin
                    case Log.Act() of
                        'x:setrange':
                            xRec.SetRange(K, 'K');
                        'x:setkey':
                            xRec.SetCurrentKey(K);
                        'r:setrange':
                            Rec.SetRange(K, 'K');
                        'r:setkey':
                            Rec.SetCurrentKey(K);
                    end;
                    XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
                    RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
                    Log.Add2('XMDw', XS, RS);
                end;
            end;
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XGR', XS, RS);
        if Log.Hit('XGR') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XGRw', XS, RS);
        end;
    end;
    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XCR', XS, RS);
        if Log.Hit('XCR') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XCRw', XS, RS);
        end;
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XNR', XS, RS);
        if Log.Hit('XNR') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XNRw', XS, RS);
        end;
    end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XIR', XS, RS);
        if Log.Hit('XIR') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XIRw', XS, RS);
        end;
        exit(true);
    end;
    trigger OnModifyRecord(): Boolean
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XMR', XS, RS);
        if Log.Hit('XMR') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XMRw', XS, RS);
        end;
        exit(true);
    end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XQC', XS, RS);
        if Log.Hit('XQC') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XQCw', XS, RS);
        end;
        exit(true);
    end;
    trigger OnClosePage()
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XCL', XS, RS);
        if Log.Hit('XCL') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XCLw', XS, RS);
        end;
    end;
    trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text])
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XBC', XS, RS);
        if Log.Hit('XBC') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XBCw', XS, RS);
        end;
    end;
    trigger OnPageBackgroundTaskError(TaskId: Integer; ErrorCode: Text; ErrorText: Text; ErrorCallStack: Text; var IsHandled: Boolean)
    var
        Log: Codeunit "NB3 PK Log";
        XS: Text;
        RS: Text;
    begin
        XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
        RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
        Log.Add2('XBE', XS, RS);
        if Log.Hit('XBE') then begin
            case Log.Act() of
                'x:setrange':
                    xRec.SetRange(K, 'K');
                'x:setkey':
                    xRec.SetCurrentKey(K);
                'r:setrange':
                    Rec.SetRange(K, 'K');
                'r:setkey':
                    Rec.SetCurrentKey(K);
            end;
            XS := Log.S(xRec.GetFilters(), xRec.CurrentKey());
            RS := Log.S(Rec.GetFilters(), Rec.CurrentKey());
            Log.Add2('XBEw', XS, RS);
        end;
        IsHandled := true;
    end;
}
