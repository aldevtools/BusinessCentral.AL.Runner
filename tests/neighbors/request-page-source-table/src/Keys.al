// A typed primary key on a request page with a source table. Rows A and B exist; the handler types B (taken) or Z (free).
codeunit 77195 "NB RS Key Log"
{
    SingleInstance = true;

    var
        Txt: Text;
        Ans: Integer;
        Asked: Integer;

    // 1: OnQueryClosePage answers true. 4: false the first time, then true.
    procedure Start(NewAns: Integer)
    var
        Row: Record "NB RS Row";
    begin
        Row.DeleteAll();
        Commit();
        Txt := '';
        Ans := NewAns;
        Asked := 0;
        ClearLastError();
    end;

    procedure Add(Line: Text)
    begin
        Txt += Line + ';';
    end;

    procedure Joined(): Text
    begin
        exit(Txt);
    end;

    procedure Fill(var R: Record "NB RS Row")
    var
        I: Integer;
    begin
        for I := 1 to 2 do begin
            R.Init();
            R.Code := CopyStr('AB', I, 1);
            R.Insert();
        end;
        R.FindFirst();
    end;

    local procedure State(var R: Record "NB RS Row") T: Text
    var
        C: Record "NB RS Row" temporary;
        D: Record "NB RS Row";
    begin
        T := R.Code + '[';
        if R.IsTemporary() then begin
            C.Copy(R, true);
            if C.FindSet() then
                repeat
                    T += C.Code;
                until C.Next() = 0;
        end else
            if D.FindSet() then
                repeat
                    T += D.Code;
                until D.Next() = 0;
        T += ']';
    end;

    procedure Query(var R: Record "NB RS Row"; X: Code[20]; A: Action): Boolean
    begin
        Asked += 1;
        Add('q ' + Format(A) + ' ' + State(R) + ' x=' + X + ' ' + GetLastErrorCode());
        // 5: raises the first time, then true.
        if (Ans = 5) and (Asked = 1) then
            Error('boom');
        exit((Ans = 1) or (Asked > 1));
    end;

    procedure Closed(var R: Record "NB RS Row")
    begin
        Add('c ' + State(R));
    end;
}

// Temporary source, OnModifyRecord that refuses, no OnAfterGetRecord.
report 77195 "NB RS Key"
{
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "NB RS Row";
        SourceTableTemporary = true;

        layout
        {
            area(Content)
            {
                field(CodeCtl; Rec.Code) { }
            }
        }

        trigger OnOpenPage()
        begin
            Log.Fill(Rec);
        end;

        trigger OnModifyRecord(): Boolean
        begin
            Log.Add('mod');
            exit(false);
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            exit(Log.Query(Rec, xRec.Code, CloseAction));
        end;

        trigger OnClosePage()
        begin
            Log.Closed(Rec);
        end;
    }

    trigger OnPreReport()
    begin
        Log.Add('RUN');
    end;

    var
        Log: Codeunit "NB RS Key Log";
}

// Temporary source with OnAfterGetRecord.
report 77196 "NB RS Key Get"
{
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "NB RS Row";
        SourceTableTemporary = true;

        layout
        {
            area(Content)
            {
                field(CodeCtl; Rec.Code) { }
            }
        }

        trigger OnOpenPage()
        begin
            Log.Fill(Rec);
        end;

        trigger OnAfterGetRecord()
        begin
            Log.Add('agr ' + Rec.Code);
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            exit(Log.Query(Rec, xRec.Code, CloseAction));
        end;

        trigger OnClosePage()
        begin
            Log.Closed(Rec);
        end;
    }

    trigger OnPreReport()
    begin
        Log.Add('RUN');
    end;

    var
        Log: Codeunit "NB RS Key Log";
}

// Stored source.
report 77197 "NB RS Key Stored"
{
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "NB RS Row";

        layout
        {
            area(Content)
            {
                field(CodeCtl; Rec.Code) { }
            }
        }

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            exit(Log.Query(Rec, xRec.Code, CloseAction));
        end;

        trigger OnClosePage()
        begin
            Log.Closed(Rec);
        end;
    }

    trigger OnPreReport()
    begin
        Log.Add('RUN');
    end;

    var
        Log: Codeunit "NB RS Key Log";
}

// Temporary source with OnAfterGetCurrRecord and no OnAfterGetRecord.
report 77198 "NB RS Key Curr"
{
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "NB RS Row";
        SourceTableTemporary = true;

        layout
        {
            area(Content)
            {
                field(CodeCtl; Rec.Code) { }
            }
        }

        trigger OnOpenPage()
        begin
            Log.Fill(Rec);
        end;

        trigger OnAfterGetCurrRecord()
        begin
            Log.Add('agcr ' + Rec.Code);
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            exit(Log.Query(Rec, xRec.Code, CloseAction));
        end;

        trigger OnClosePage()
        begin
            Log.Closed(Rec);
        end;
    }

    trigger OnPreReport()
    begin
        Log.Add('RUN');
    end;

    var
        Log: Codeunit "NB RS Key Log";
}

page 77195 "NB RS Other List"
{
    PageType = List;
    SourceTable = "NB RS Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec.Code) { }
            }
        }
    }
}
