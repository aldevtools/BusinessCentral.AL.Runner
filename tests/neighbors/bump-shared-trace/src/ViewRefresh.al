// A view refresh page of ListValidateViewReads / LT RFU whose ChangeView also calls the shared trace's Add: a trace call
// one level below the page's triggers. The pinned ChangeView body does not make that call, so the page is none of the
// cells' and keeps main's answer.
table 50140 "LT RFU Line"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Group Code"; Code[10]) { }
        field(2; "Entry No."; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            var
                Log: Codeunit "LT RFU Log";
            begin
                Log.Add('T.V(' + Name + ')');
            end;
        }
        field(4; Value; Text[30]) { }
    }

    keys
    {
        key(PK; "Group Code", "Entry No.") { Clustered = true; }
    }
}

codeunit 50141 "LT RFU Log"
{
    SingleInstance = true;

    var
        Buffer: Text;
        Filtering: Integer;
        Updating: Integer;

    procedure Add(Entry: Text)
    begin
        Buffer += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Buffer;
        Buffer := '';
        exit(Result);
    end;

    procedure Setup(NewFilter: Integer; NewUpdate: Integer)
    begin
        Buffer := '';
        Filtering := NewFilter;
        Updating := NewUpdate;
    end;

    procedure FilterStep(): Integer
    begin
        exit(Filtering);
    end;

    procedure UpdateStep(): Integer
    begin
        exit(Updating);
    end;
}

page 50142 "LT RFU Lines"
{
    PageType = List;
    SourceTable = "LT RFU Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('P.V(' + Rec.Name + ')');
                        ChangeView();
                    end;
                }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.Update(false);
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ChangeViewAction)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('P.A(' + Rec.Name + ')');
                    ChangeView();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('P.AGR(' + Rec.Name + ')');
    end;

    var
        Log: Codeunit "LT RFU Log";

    local procedure ChangeView()
    var
        Trace: Codeunit "SH Trace";
    begin
        Trace.Add('C');
        case Log.FilterStep() of
            1:
                Rec.SetRange("Group Code", 'G1');
            2:
                Rec.SetFilter("Group Code", 'G1');
            3:
                Rec.Reset();
            4:
                Rec.SetRange("Group Code", 'G0');
        end;
        case Log.UpdateStep() of
            1:
                CurrPage.Update(false);
            2:
                CurrPage.Update(true);
        end;
    end;
}

codeunit 50143 "LT RFU Inner Trace"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RFU_Lines_ChangeViewCallsTrace_SetName()
    var
        Line: Record "LT RFU Line";
        Lines: TestPage "LT RFU Lines";
        Log: Codeunit "LT RFU Log";
        Observer: Codeunit "Probe Observer";
    begin
        Line.DeleteAll();
        AddRow('G0', 1, 'A');
        AddRow('G1', 2, 'B');
        AddRow('G1', 3, 'C');
        Commit();
        Log.Setup(1, 1);
        Observer.Expect('setname', 'T.V(C2);P.V(C2);P.AGR(C2);');
        Lines.OpenEdit();
        Lines.Last();
        Log.Take();
        Lines.Name.SetValue('C2');
        Observer.Observe('setname', Log.Take());
        Lines.Close();
        Observer.Verify();
    end;

    local procedure AddRow(GroupCode: Code[10]; EntryNo: Integer; Name: Text[30])
    var
        Line: Record "LT RFU Line";
    begin
        Line.Init();
        Line."Group Code" := GroupCode;
        Line."Entry No." := EntryNo;
        Line.Name := Name;
        Line.Insert();
    end;
}
