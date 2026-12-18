// Neighbors of the round-10 cells of corpus PR 2136 (Twin10): the report shapes the gate serves in an unlowered session, and the
// shapes beside them that it still refuses. Each report states InherentPermissions = X; its twin without the property is main's.
table 51100 "RIR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Grp; Integer) { }
        field(3; Val; Text[10]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 51101 "RIR Log"
{
    fields
    {
        field(1; Name; Text[50]) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Name) { Clustered = true; } }
}

// Cells 1 and 2 (G1_S1 :1223, G1_S2 :1373): two top-level items over one table.
report 51110 "RIR Siblings X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rir.rdlc';
    InherentPermissions = X;
    dataset
    {
        dataitem(A; "RIR Row") { column(CA; Id) { } }
        dataitem(B; "RIR Row") { column(CB; Id) { } }
    }
}

// Cell 4 (G1_S4 :1643): a chain of linked items, each naming its parent.
report 51111 "RIR Chain X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rir.rdlc';
    InherentPermissions = X;
    dataset
    {
        dataitem(P; "RIR Row")
        {
            DataItemTableView = sorting(Id) where(Id = filter(1 .. 2));
            column(CP; Id) { }
            dataitem(C; "RIR Row")
            {
                DataItemTableView = sorting(Id) where(Id = filter(1 .. 2));
                DataItemLinkReference = P;
                DataItemLink = Grp = field(Grp);
                column(CC; Id) { }
                dataitem(G; "RIR Row")
                {
                    DataItemTableView = sorting(Id);
                    DataItemLinkReference = C;
                    DataItemLink = Id = field(Id);
                    column(CG; Id) { }
                }
            }
        }
    }
}

// Cell 7 (G1_S7 :1853): a nested linked item under the first of two top-level items.
report 51112 "RIR Forest X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rir.rdlc';
    InherentPermissions = X;
    dataset
    {
        dataitem(A; "RIR Row")
        {
            column(CA; Id) { }
            dataitem(N; "RIR Row")
            {
                DataItemLinkReference = A;
                DataItemLink = Id = field(Id);
                column(CN; Id) { }
            }
        }
        dataitem(B; "RIR Row") { column(CB; Id) { } }
    }
}

// The chain of cell 4 with a link on a Text field: no cell linked on one.
report 51113 "RIR Text Link X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rir.rdlc';
    InherentPermissions = X;
    dataset
    {
        dataitem(P; "RIR Row")
        {
            column(CP; Id) { }
            dataitem(C; "RIR Row")
            {
                DataItemLinkReference = P;
                DataItemLink = Val = field(Val);
                column(CC; Id) { }
            }
        }
    }
}

// The chain of cell 4 whose last item names the grandparent: no cell did.
report 51114 "RIR Far Reference X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rir.rdlc';
    InherentPermissions = X;
    dataset
    {
        dataitem(P; "RIR Row")
        {
            column(CP; Id) { }
            dataitem(C; "RIR Row")
            {
                DataItemLinkReference = P;
                DataItemLink = Id = field(Id);
                column(CC; Id) { }
                dataitem(G; "RIR Row")
                {
                    DataItemLinkReference = P;
                    DataItemLink = Id = field(Id);
                    column(CG; Id) { }
                }
            }
        }
    }
}

// Two items with a view outside the grammar of the cells' views (no sorting clause).
report 51115 "RIR View X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rir.rdlc';
    InherentPermissions = X;
    dataset
    {
        dataitem(A; "RIR Row") { column(CA; Id) { } }
        dataitem(B; "RIR Row")
        {
            DataItemTableView = where(Id = const(1));
            column(CB; Id) { }
        }
    }
}

// Three siblings over two tables.
report 51116 "RIR Three Tables X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rir.rdlc';
    InherentPermissions = X;
    dataset
    {
        dataitem(A; "RIR Row") { column(CA; Id) { } }
        dataitem(B; "RIR Log") { column(CB; Name) { } }
        dataitem(C; "RIR Row") { column(CC; Id) { } }
    }
}

// The chain of cell 4 without the DataItemLinkReference every cell states.
report 51117 "RIR Chain No Reference X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rir.rdlc';
    InherentPermissions = X;
    dataset
    {
        dataitem(P; "RIR Row")
        {
            column(CP; Id) { }
            dataitem(C; "RIR Row")
            {
                DataItemLink = Grp = field(Grp);
                column(CC; Id) { }
                dataitem(G; "RIR Row")
                {
                    DataItemLink = Id = field(Id);
                    column(CG; Id) { }
                }
            }
        }
    }
}

// Cells 12b (G3_12b_ok_NoRef_Dropped :2333, _RecordRef_Dropped :2393): a rendering section, an item and an OnPreReport.
report 51120 "RIR Render Pre X"
{
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(A; "RIR Row") { column(CA; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rir.rdlc'; } }
    trigger OnPreReport() begin end;
}

// The same with a request page of OnOpenPage alone (FRP): the dropped result has no cell.
report 51121 "RIR Render Page X"
{
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(A; "RIR Row") { column(CA; Id) { } } }
    requestpage
    {
        layout { area(Content) { field(T; T) { ApplicationArea = All; } } }
        trigger OnOpenPage() begin end;
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rir.rdlc'; } }
    var T: Text[10];
    trigger OnPreReport() begin end;
}

// Cell 11c (G2_11c_SAW :3917): a request page with OnOpenPage and OnQueryClosePage, started by SaveAs only.
report 51122 "RIR Closing Page X"
{
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(A; "RIR Row") { column(CA; Id) { } } }
    requestpage
    {
        layout { area(Content) { field(T; T) { ApplicationArea = All; } } }
        trigger OnOpenPage() begin end;
        trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(true); end;
    }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rir.rdlc'; } }
    var T: Text[10];
}

// Cells 23 and 24 (G5_23 :2993, G5_24 :3033): ProcessingOnly, no item, OnPostReport alone.
report 51130 "RIR Post Only X"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    trigger OnPostReport() begin end;
}

// Cells 13 to 18 (G4 :2513-:2663): the first use of a variable by a public procedure with one Text parameter, then UseRequestPage(false) and Run.
report 51131 "RIR First Use X"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    trigger OnPreReport() begin end;
    procedure SetGlobal(NewValue: Text) begin Gl := NewValue; end;
    procedure Touch() begin end;
    procedure SetNumber(NewValue: Integer) begin Number := NewValue; end;
    procedure SetByVar(var NewValue: Text) begin Gl := NewValue; end;
    var Gl: Text; Number: Integer;
}

// Cell 28 (G5_28 :3246, :3279, :3312, :3345): ProcessingOnly, no item, OnPreReport and OnPostReport, Run(Id, false).
report 51132 "RIR Pre Post X"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    trigger OnPreReport() begin end;
    trigger OnPostReport() begin end;
}

// An RDLC report with an item: the method attribute of cell 28 has no cell for Run(Id, false) of it.
report 51133 "RIR Item Run X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(A; "RIR Row") { column(CA; Id) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rir.rdlc'; } }
    trigger OnPreReport() begin end;
}

// A report without either property: the control that runs on every version and on main.
report 51140 "RIR Plain"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    trigger OnPreReport() begin end;
}

// G5_20 (:2753, :2783): a nested temporary item over the parent's own table; the dropped result has no cell.
report 51141 "RIR Own Temp X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rir.rdlc';
    InherentPermissions = X;
    dataset
    {
        dataitem(A; "RIR Row")
        {
            column(CA; Id) { }
            dataitem(T; "RIR Row") { UseTemporary = true; column(CT; Id) { } }
        }
    }
    trigger OnPreReport() begin end;
}

// G5_19 (:2693): an order(descending) view; the dropped result has no cell.
report 51142 "RIR Order X"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/Rir.rdlc';
    InherentPermissions = X;
    dataset { dataitem(A; "RIR Row") { DataItemTableView = sorting(Id) order(descending); column(CA; Id) { } } }
    trigger OnPreReport() begin end;
}

// G3_12b (:2333-:2483): the virtual Integer table with a filter on Number, an OnPreReport; the dropped result is served.
report 51145 "RIR Integer Pre X"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    InherentPermissions = X;
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = filter(1 .. 3)); column(Num; Number) { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = './src/Rir.rdlc'; } }
    trigger OnPreReport() begin end;
}
