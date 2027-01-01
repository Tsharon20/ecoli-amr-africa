import pandas as pd
x = pd.read_excel("metadata/mgen-8-863-s002.xlsx")
x = x[x["sample_accession"].notna()].copy()        # drops the empty 69th row
drugs = list(x.columns[259:275])                    # the 16 antibiotic columns
print("isolates:", len(x))
print("antibiotic columns:", drugs)
print()
for d in drugs:
    print(d, x[d].value_counts(dropna=False).to_dict())
runs = pd.read_csv("metadata/PRJEB29739_runs.tsv", sep="\t")
keep = ["sample_accession","run_accession","library_layout","instrument_platform","read_count","fastq_ftp"]
m = x[["id","Alternative_sample_id","sample_accession","run_accession","Sentinel","Year","Specimen_type","ST","phylogroup"] + drugs].merge(
    runs[keep].rename(columns={"run_accession":"ena_run"}), on="sample_accession", how="left")
print()
print("rows after merge:", len(m), "| rows with reads:", m["fastq_ftp"].notna().sum())
print("run accession in Excel equals ENA run:", (m["run_accession"] == m["ena_run"]).sum())
m.to_csv("metadata/nigeria_ecoli_68_samples.csv", index=False)
print("saved metadata/nigeria_ecoli_68_samples.csv")
