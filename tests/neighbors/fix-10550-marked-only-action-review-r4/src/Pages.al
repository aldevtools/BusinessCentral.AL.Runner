// The 80 cells of corpus pull request 2675 that a save by a page action and a SetValue of a page variable add
// (pages/marked-only-action-rows/MarkedOnlyActionRows.al:2648 to 5042, pages in MarkedOnlyActionSave.al), with the
// values BC gave. Same objects and test names; only the pages these tests open are here.

codeunit 76410 "REC MarkedMoves Log"
{
    SingleInstance = true;

    var
        Trace: Text;
        Total: Integer;
        Preset: Text;
        ActionScript: Text;

    procedure Reset(NewTotal: Integer; NewPreset: Text)
    begin
        Trace := '';
        Total := NewTotal;
        Preset := NewPreset;
    end;

    procedure Add(EventText: Text)
    begin
        if Trace <> '' then
            Trace += ' ';
        Trace += EventText;
    end;

    procedure Get(): Text
    begin
        exit(Trace);
    end;

    procedure Rows(): Integer
    begin
        exit(Total);
    end;

    procedure PresetMarks(): Text
    begin
        exit(Preset);
    end;

    procedure SetScript(NewScript: Text)
    begin
        ActionScript := NewScript;
    end;

    procedure Script(): Text
    begin
        exit(ActionScript);
    end;
}

table 76400 "REC MarkedMoves Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; No; Integer) { }
        field(2; Alt; Integer) { }
        field(3; Val; Integer)
        {
            trigger OnValidate()
            var
                Log: Codeunit "REC MarkedMoves Log";
            begin
                Log.Add('tv' + Format(No) + ':' + Format(Val));
            end;
        }
    }
    keys
    {
        key(PK; No) { Clustered = true; }
        key(K2; Alt) { }
    }

    trigger OnModify()
    var
        Log: Codeunit "REC MarkedMoves Log";
    begin
        Log.Add('om' + Format(No) + ':' + Format(xRec.Val) + '>' + Format(Val));
    end;
}

page 76400 "REC MarkedMoves Part"
{
    PageType = ListPart;
    SourceTable = "REC MarkedMoves Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(No; Rec.No) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "REC MarkedMoves Log";
    begin
        Log.Add('part' + Format(Rec.No));
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "REC MarkedMoves Log";
    begin
        Log.Add('pcur' + Format(Rec.No));
    end;
}

page 76407 "REC MarkedSave Run"
{
    PageType = List;
    SourceTable = "REC MarkedMoves Row";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.No) + Format(Marked, 0, 2));
                    end;
                }
                field(No; Rec.No)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field(Val; Rec.Val)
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
            action(Run)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Step: Text;
                begin
                    foreach Step in Log.Script().Split(',') do
                        case Step of
                            'move':
                                Rec.FindLast();
                            'chg':
                                Rec.Val := 999;
                            'chg2':
                                Rec.Val := 555;
                            'on':
                                Rec.MarkedOnly(true);
                            'off':
                                Rec.MarkedOnly(false);
                            'save':
                                CurrPage.SaveRecord();
                            'upd':
                                CurrPage.Update(true);
                            'keep':
                                Rec.MarkedOnly(true);
                        end;
                    Log.Add('act:' + Format(Rec.No) + '/' + Format(Rec.Val) + '/' + Format(Rec.MarkedOnly(), 0, 2));
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.No));
        Marked := Rec.Mark();
    end;

    var
        Log: Codeunit "REC MarkedMoves Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
        PageVar: Text;
}

page 76408 "REC MarkedSave Full"
{
    PageType = List;
    SourceTable = "REC MarkedMoves Row";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.No) + Format(Marked, 0, 2));
                    end;
                }
                field(No; Rec.No)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field(Val; Rec.Val)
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
            action(Run)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Step: Text;
                begin
                    foreach Step in Log.Script().Split(',') do
                        case Step of
                            'move':
                                Rec.FindLast();
                            'chg':
                                Rec.Val := 999;
                            'chg2':
                                Rec.Val := 555;
                            'on':
                                Rec.MarkedOnly(true);
                            'off':
                                Rec.MarkedOnly(false);
                            'save':
                                CurrPage.SaveRecord();
                            'upd':
                                CurrPage.Update(true);
                            'keep':
                                Rec.MarkedOnly(true);
                        end;
                    Log.Add('act:' + Format(Rec.No) + '/' + Format(Rec.Val) + '/' + Format(Rec.MarkedOnly(), 0, 2));
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.No));
        Marked := Rec.Mark();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('agcr' + Format(Rec.No));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('pom' + Format(Rec.No) + ':' + Format(xRec.Val) + '>' + Format(Rec.Val));
        exit(true);
    end;

    var
        Log: Codeunit "REC MarkedMoves Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
        PageVar: Text;
}

page 76409 "REC MarkedSave VarShown"
{
    PageType = List;
    SourceTable = "REC MarkedMoves Row";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.No) + Format(Marked, 0, 2));
                    end;
                }
                field(No; Rec.No)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field(Val; Rec.Val)
                {
                    ApplicationArea = All;
                }
                field(PV; PageVar)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('pgv' + Format(Rec.No) + ':' + Format(Rec.Val) + ':' + PageVar);
                    end;
                }
            }
            part(Sub; "REC MarkedMoves Part")
            {
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Show)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ShowMarkedOnly := not ShowMarkedOnly;
                    Rec.MarkedOnly(ShowMarkedOnly);
                    Log.Add('act:' + Format(Rec.No) + '/' + Format(Rec.MarkedOnly(), 0, 2));
                end;
            }
            action(Noop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act:' + Format(Rec.No) + '/' + Format(Rec.Val) + '/' + PageVar);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.No));
        Marked := Rec.Mark();
    end;

    var
        Log: Codeunit "REC MarkedMoves Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
        PageVar: Text;
}

page 76410 "REC MarkedSave VarLinked"
{
    PageType = List;
    SourceTable = "REC MarkedMoves Row";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.No) + Format(Marked, 0, 2));
                    end;
                }
                field(No; Rec.No)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field(Val; Rec.Val)
                {
                    ApplicationArea = All;
                }
                field(PV; PageVar)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('pgv' + Format(Rec.No) + ':' + Format(Rec.Val) + ':' + PageVar);
                    end;
                }
            }
            part(Sub; "REC MarkedMoves Part")
            {
                ApplicationArea = All;
                SubPageLink = No = field(No);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Show)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ShowMarkedOnly := not ShowMarkedOnly;
                    Rec.MarkedOnly(ShowMarkedOnly);
                    Log.Add('act:' + Format(Rec.No) + '/' + Format(Rec.MarkedOnly(), 0, 2));
                end;
            }
            action(Noop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act:' + Format(Rec.No) + '/' + Format(Rec.Val) + '/' + PageVar);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.No));
        Marked := Rec.Mark();
    end;

    var
        Log: Codeunit "REC MarkedMoves Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
        PageVar: Text;
}

page 76414 "REC MarkedSave VarNone"
{
    PageType = List;
    SourceTable = "REC MarkedMoves Row";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Mark; Marked)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Mark(Marked);
                        Log.Add('val' + Format(Rec.No) + Format(Marked, 0, 2));
                    end;
                }
                field(No; Rec.No)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field(Val; Rec.Val)
                {
                    ApplicationArea = All;
                }
                field(PV; PageVar)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('pgv' + Format(Rec.No) + ':' + Format(Rec.Val) + ':' + PageVar);
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Show)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    ShowMarkedOnly := not ShowMarkedOnly;
                    Rec.MarkedOnly(ShowMarkedOnly);
                    Log.Add('act:' + Format(Rec.No) + '/' + Format(Rec.MarkedOnly(), 0, 2));
                end;
            }
            action(Noop)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('act:' + Format(Rec.No) + '/' + Format(Rec.Val) + '/' + PageVar);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        i: Integer;
        Part: Text;
    begin
        Log.Add('open');
        if Log.PresetMarks() <> '' then
            foreach Part in Log.PresetMarks().Split(',') do begin
                Evaluate(i, Part);
                Rec.Get(i);
                Rec.Mark(true);
            end;
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('agr' + Format(Rec.No));
        Marked := Rec.Mark();
    end;

    var
        Log: Codeunit "REC MarkedMoves Log";
        Marked: Boolean;
        ShowMarkedOnly: Boolean;
        PageVar: Text;
}
