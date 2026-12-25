// The extensions of corpus pull request 2717 (RMIModifyAddedDataItems.Codeunit.al): the higher id is declared first.
reportextension 50871 "RMI Modify Alpha" extends "Get Demand"
{
    dataset
    {
        modify(SalesOrderLine)
        {
            trigger OnBeforePreDataItem()
            begin
                Push('sol.BeforePre');
            end;

            trigger OnAfterPreDataItem()
            begin
                Push('sol.AfterPre');
            end;

            trigger OnBeforeAfterGetRecord()
            begin
                Push('sol.BeforeAGR');
                if Trace.Mode() = 1 then
                    SalesOrderLine.Qty := 14;
            end;

            trigger OnAfterAfterGetRecord()
            begin
                Push('sol.AfterAGR');
                if Trace.Mode() = 1 then
                    SalesOrderLine.Qty := 24;
            end;

            trigger OnBeforePostDataItem()
            begin
                Push('sol.BeforePost');
            end;

            trigger OnAfterPostDataItem()
            begin
                Push('sol.AfterPost');
            end;
        }
        modify(AssemblyLine)
        {
            trigger OnBeforePreDataItem()
            begin
                Push('asm.BeforePre');
            end;

            trigger OnAfterPreDataItem()
            begin
                Push('asm.AfterPre');
            end;

            trigger OnBeforeAfterGetRecord()
            begin
                Push('asm.BeforeAGR');
                if Trace.Mode() = 1 then
                    AssemblyLine.Qty := 12;
            end;

            trigger OnAfterAfterGetRecord()
            begin
                Push('asm.AfterAGR');
                if Trace.Mode() = 1 then
                    AssemblyLine.Qty := 22;
            end;

            trigger OnBeforePostDataItem()
            begin
                Push('asm.BeforePost');
            end;

            trigger OnAfterPostDataItem()
            begin
                Push('asm.AfterPost');
            end;
        }
    }

    var
        Trace: Codeunit "Demand Trace";

    local procedure Push(Event: Text)
    begin
        Trace.Push('hi.' + Event);
    end;
}

reportextension 50870 "RMI Modify Zeta" extends "Get Demand"
{
    dataset
    {
        modify(SalesOrderLine)
        {
            trigger OnBeforePreDataItem()
            begin
                Push('sol.BeforePre');
            end;

            trigger OnAfterPreDataItem()
            begin
                Push('sol.AfterPre');
            end;

            trigger OnBeforeAfterGetRecord()
            begin
                Push('sol.BeforeAGR');
                if Trace.Mode() = 1 then
                    SalesOrderLine.Qty := 13;
            end;

            trigger OnAfterAfterGetRecord()
            begin
                Push('sol.AfterAGR');
                if Trace.Mode() = 1 then
                    SalesOrderLine.Qty := 23;
            end;

            trigger OnBeforePostDataItem()
            begin
                Push('sol.BeforePost');
            end;

            trigger OnAfterPostDataItem()
            begin
                Push('sol.AfterPost');
            end;
        }
        modify(ServiceOrderLine)
        {
            trigger OnBeforePreDataItem()
            begin
                Push('sv.BeforePre');
            end;

            trigger OnAfterPreDataItem()
            begin
                Push('sv.AfterPre');
            end;

            trigger OnBeforeAfterGetRecord()
            begin
                Push('sv.BeforeAGR');
            end;

            trigger OnAfterAfterGetRecord()
            begin
                Push('sv.AfterAGR');
            end;

            trigger OnBeforePostDataItem()
            begin
                Push('sv.BeforePost');
            end;

            trigger OnAfterPostDataItem()
            begin
                Push('sv.AfterPost');
            end;
        }
        modify(AssemblyLine)
        {
            trigger OnBeforePreDataItem()
            begin
                Push('asm.BeforePre');
                if Trace.Mode() = 2 then
                    CurrReport.Break();
            end;

            trigger OnAfterPreDataItem()
            begin
                Push('asm.AfterPre');
                if Trace.Mode() = 3 then
                    CurrReport.Break();
            end;

            trigger OnBeforeAfterGetRecord()
            begin
                Push('asm.BeforeAGR');
                if Trace.Mode() = 1 then
                    AssemblyLine.Qty := 11;
                if Trace.Mode() = 4 then begin
                    Push('asm.SkipBefore');
                    CurrReport.Skip();
                end;
            end;

            trigger OnAfterAfterGetRecord()
            begin
                Push('asm.AfterAGR');
                if Trace.Mode() = 1 then
                    AssemblyLine.Qty := 21;
                if Trace.Mode() = 5 then begin
                    Push('asm.SkipAfter');
                    CurrReport.Skip();
                end;
            end;

            trigger OnBeforePostDataItem()
            begin
                Push('asm.BeforePost');
            end;

            trigger OnAfterPostDataItem()
            begin
                Push('asm.AfterPost');
            end;
        }
    }

    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(RmiFlag; RmiFlag) { ApplicationArea = All; }
            }
        }
    }

    var
        Trace: Codeunit "Demand Trace";
        RmiFlag: Boolean;

    local procedure Push(Event: Text)
    begin
        if RmiFlag then
            Event += '+flag';
        Trace.Push('lo.' + Event);
    end;
}

reportextension 50872 "RMI Doc Entries" extends "Doc Entries"
{
    dataset
    {
        add(ServiceEntry)
        {
            column(RmiServRow; Kind + ':' + Format("No.", 0, 9)) { }
        }
        add(CapacityEntry)
        {
            column(RmiCapRow; Kind + ':' + Format("No.", 0, 9)) { }
        }
    }
}
