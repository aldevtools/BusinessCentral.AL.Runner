// Neighbors of the request page whose OnQueryClosePage answers false (runner issue 8194, corpus PR 2319), review round 2:
// what the report reads from the request page (OnPreReport, the dataset) after a vetoed OK or Cancel, for a Date, a Text, a Decimal,
// a Code, a Boolean and an Option field, and for a data item with a request filter field. The expected texts are what a local BC
// of each of the three newest majors gave (27.5, 28.5, 29.0; the same on all; observe run of this app in assert form).

codeunit 78700 "OV Log"
{
    SingleInstance = true;

    var
        Events: Text;
        HandlerMode: Text;

    procedure Reset(NewMode: Text)
    begin
        Events := '';
        HandlerMode := NewMode;
        ClearLastError();
    end;

    procedure Add(EventText: Text)
    begin
        if Events <> '' then
            Events += ' > ';
        Events += EventText;
    end;

    procedure Mode(): Text
    begin
        exit(HandlerMode);
    end;

    procedure Expect(Name: Text; ExpectedEvents: Text; ExpectedCode: Text; ExpectedText: Text)
    var
        LastText: Text;
    begin
        LastText := CopyStr(GetLastErrorText(), 1, 150);
        if (Events <> ExpectedEvents) or (GetLastErrorCode() <> ExpectedCode) or (LastText <> ExpectedText) then
            Error('%1: expected events [%2] code [%3] text [%4] but got events [%5] code [%6] text [%7]',
                Name, ExpectedEvents, ExpectedCode, ExpectedText, Events, GetLastErrorCode(), LastText);
    end;
}

report 78710 "OV Vals"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset
    {
        dataitem(Int; Integer)
        {
            DataItemTableView = where(Number = filter(1));

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "OV Log";
            begin
                Log.Add('OnAfterGetRecord ' + Vals());
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; EndingDate) { Caption = 'F1'; ApplicationArea = All; 
                    trigger OnValidate()
                    var
                        Log: Codeunit "OV Log";
                    begin
                        Log.Add('OnValidate:F1');
                        if EndingDate = 0D then
                            Error('You must specify a value.');
                    end;
 }
                field(F2; NameText) { Caption = 'F2'; ApplicationArea = All;  }
                field(F3; Amount) { Caption = 'F3'; ApplicationArea = All;  }
                field(F4; CodeVal) { Caption = 'F4'; ApplicationArea = All;  }
                field(F5; Flag) { Caption = 'F5'; ApplicationArea = All;  }
                field(F6; Opt) { Caption = 'F6'; ApplicationArea = All;  }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "OV Log";
        begin
            Log.Add('OnOpenPage');
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "OV Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "OV Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            exit(false);
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Add('OnPreReport ' + Vals());
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Add('OnPostReport');
    end;

    local procedure Vals(): Text
    begin
        exit('D=' + Format(EndingDate, 0, 9) + ' T=' + NameText + ' N=' + Format(Amount, 0, 9) + ' C=' + CodeVal + ' B=' + Format(Flag, 0, 9) + ' O=' + Format(Opt));
    end;

    var
        EndingDate: Date;
        NameText: Text[30];
        Amount: Decimal;
        CodeVal: Code[10];
        Flag: Boolean;
        Opt: Option First,Second,Third;
}

report 78711 "OV ValsOpen"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset
    {
        dataitem(Int; Integer)
        {
            DataItemTableView = where(Number = filter(1));

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "OV Log";
            begin
                Log.Add('OnAfterGetRecord ' + Vals());
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; EndingDate) { Caption = 'F1'; ApplicationArea = All; 
                    trigger OnValidate()
                    var
                        Log: Codeunit "OV Log";
                    begin
                        Log.Add('OnValidate:F1');
                        if EndingDate = 0D then
                            Error('You must specify a value.');
                    end;
 }
                field(F2; NameText) { Caption = 'F2'; ApplicationArea = All;  }
                field(F3; Amount) { Caption = 'F3'; ApplicationArea = All;  }
                field(F4; CodeVal) { Caption = 'F4'; ApplicationArea = All;  }
                field(F5; Flag) { Caption = 'F5'; ApplicationArea = All;  }
                field(F6; Opt) { Caption = 'F6'; ApplicationArea = All;  }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "OV Log";
        begin
            Log.Add('OnOpenPage');
            EndingDate := DMY2Date(30, 6, 2025);
            NameText := 'init';
            Amount := 1.5;
            CodeVal := 'IN';
            Flag := true;
            Opt := Opt::First;
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "OV Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "OV Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            exit(false);
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Add('OnPreReport ' + Vals());
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Add('OnPostReport');
    end;

    local procedure Vals(): Text
    begin
        exit('D=' + Format(EndingDate, 0, 9) + ' T=' + NameText + ' N=' + Format(Amount, 0, 9) + ' C=' + CodeVal + ' B=' + Format(Flag, 0, 9) + ' O=' + Format(Opt));
    end;

    var
        EndingDate: Date;
        NameText: Text[30];
        Amount: Decimal;
        CodeVal: Code[10];
        Flag: Boolean;
        Opt: Option First,Second,Third;
}

report 78712 "OV Filter"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset
    {
        dataitem(Int; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 3));
            RequestFilterFields = Number;

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "OV Log";
            begin
                Log.Add('OnAfterGetRecord:' + Format(Int.Number) + ' ' + Vals());
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; EndingDate) { Caption = 'F1'; ApplicationArea = All; 
                    trigger OnValidate()
                    var
                        Log: Codeunit "OV Log";
                    begin
                        Log.Add('OnValidate:F1');
                        if EndingDate = 0D then
                            Error('You must specify a value.');
                    end;
 }
                field(F2; NameText) { Caption = 'F2'; ApplicationArea = All;  }
                field(F3; Amount) { Caption = 'F3'; ApplicationArea = All;  }
                field(F4; CodeVal) { Caption = 'F4'; ApplicationArea = All;  }
                field(F5; Flag) { Caption = 'F5'; ApplicationArea = All;  }
                field(F6; Opt) { Caption = 'F6'; ApplicationArea = All;  }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "OV Log";
        begin
            Log.Add('OnOpenPage');
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "OV Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "OV Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            exit(false);
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Add('OnPreReport ' + Vals() + ' filter[' + Int.GetFilter(Number) + ']');
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Add('OnPostReport');
    end;

    local procedure Vals(): Text
    begin
        exit('D=' + Format(EndingDate, 0, 9) + ' T=' + NameText + ' N=' + Format(Amount, 0, 9) + ' C=' + CodeVal + ' B=' + Format(Flag, 0, 9) + ' O=' + Format(Opt));
    end;

    var
        EndingDate: Date;
        NameText: Text[30];
        Amount: Decimal;
        CodeVal: Code[10];
        Flag: Boolean;
        Opt: Option First,Second,Third;
}

report 78713 "OV Other"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Int; Integer)
        {
            DataItemTableView = where(Number = filter(1));
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; Count) { Caption = 'F1'; ApplicationArea = All; }
                field(F2; Stamp) { Caption = 'F2'; ApplicationArea = All; }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "OV Log";
        begin
            Log.Add('OnOpenPage');
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "OV Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "OV Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            exit(false);
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Add('OnPreReport C=' + Format(Count, 0, 9) + ' S=' + Format(Stamp, 0, 9));
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "OV Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        Count: Integer;
        Stamp: DateTime;
}

