// A table procedure reads xRec while a field trigger of the same record runs, called through a codeunit on a buffer the
// corpus did not measure (own Insert(true), Validate, Modify(true)): the runner marks that xRec as not measured. Each test
// picks one expression shape (XDR Cfg) that compares an xRec field inside a boolean operator.

table 50940 "XDR Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Cost; Decimal) { }
        field(3; Qty; Integer) { }
        field(4; Tag; Code[20]) { }
        field(5; Txt; Text[30]) { }
        field(6; Dt; Date) { }
        field(7; Flag; Boolean) { }
        field(9; G; Guid) { }
        field(8; Mode; Integer)
        {
            trigger OnValidate()
            var
                Helper: Codeunit "XDR Helper";
            begin
                Helper.Run(Rec);
            end;
        }
    }

    keys
    {
        key(PK; "No.") { }
    }

    procedure Check(By: Integer)
    var
        Cfg: Codeunit "XDR Cfg";
        Other: Record "XDR Line";
        R: Boolean;
    begin
        case Cfg.Shape() of
            'or-right-true':
                R := (xRec.Cost <> Rec.Cost) or not (By in [1, 2]);
            'or-right-false':
                R := (xRec.Cost <> Rec.Cost) or not (By in [3, 4]);
            'or-left-true':
                R := (By = 3) or (xRec.Cost <> Rec.Cost);
            'if-or-right-true':
                if (xRec.Cost <> Rec.Cost) or not (By in [1, 2]) then
                    R := true;
            'or-const':
                R := (xRec.Cost <> 0) or (By = 3);
            'or-integer':
                R := (xRec.Qty <> Rec.Qty) or (By = 3);
            'or-code':
                R := (xRec.Tag <> Rec.Tag) or (By = 3);
            'or-text':
                R := (xRec.Txt <> Rec.Txt) or (By = 3);
            'or-date':
                R := (xRec.Dt <> Rec.Dt) or (By = 3);
            'or-boolean':
                R := (xRec.Flag <> Rec.Flag) or (By = 3);
            'or-code-guid':
                R := (xRec.Tag <> Rec.G) or (By = 3);
            'or-code-text':
                R := (xRec.Tag <> Rec.Txt) or (By = 3);
            'or-integer-decimal':
                R := (xRec.Qty <> Rec.Cost) or (By = 3);
            'or-nested-other-side':
                R := (xRec.Cost <> Rec.Cost) or ((By = 4) or (By = 3));
            'or-greater':
                R := (xRec.Cost > Rec.Cost) or (By = 3);
            'and-right-false':
                R := not ((xRec.Cost <> Rec.Cost) and (By = 4));
            'xor':
                R := (xRec.Cost <> Rec.Cost) xor (By = 3);
            'or-both-xrec':
                R := (xRec.Cost <> Rec.Cost) or (xRec.Qty <> Rec.Qty);
            'or-nested':
                R := ((xRec.Cost <> Rec.Cost) or (xRec.Qty <> Rec.Qty)) or (By = 3);
            'or-call-operand':
                R := (Cfg.Same(xRec.Cost, Rec.Cost)) or (By = 3);
            'or-plain-field':
                R := xRec.Flag or (By = 3);
            'plain-compare':
                R := not (xRec.Cost = Rec.Cost);
            'or-other-record':
                begin
                    Other.Cost := 1;
                    R := (Other.Cost <> Rec.Cost) or (By = 3);
                end;
            'or-right-raises':
                R := (xRec.Cost <> Rec.Cost) or Cfg.Fail();
            'or-right-side-effect':
                R := (xRec.Cost <> Rec.Cost) or Cfg.Bump();
        end;
        Cfg.SetResult(R);
    end;
}

codeunit 50940 "XDR Helper"
{
    procedure Run(var Line: Record "XDR Line")
    begin
        Line.Check(3);
    end;
}

codeunit 50941 "XDR Cfg"
{
    SingleInstance = true;

    var
        CurrentShape: Text;
        Result: Boolean;
        Calls: Integer;

    procedure SetShape(NewShape: Text)
    begin
        CurrentShape := NewShape;
        Result := false;
        Calls := 0;
    end;

    procedure Shape(): Text
    begin
        exit(CurrentShape);
    end;

    procedure SetResult(NewResult: Boolean)
    begin
        Result := NewResult;
    end;

    procedure GetResult(): Boolean
    begin
        exit(Result);
    end;

    procedure Same(A: Decimal; B: Decimal): Boolean
    begin
        exit(A = B);
    end;

    procedure Fail(): Boolean
    begin
        Error('right operand raised');
    end;

    procedure Bump(): Boolean
    begin
        Calls += 1;
        exit(true);
    end;

    procedure GetCalls(): Integer
    begin
        exit(Calls);
    end;
}
