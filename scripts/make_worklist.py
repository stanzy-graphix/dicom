"""Create a DICOM Modality Worklist (.wl) file for the Orthanc Worklists plugin.

Run it through scripts/new-worklist.ps1 (uses a throwaway Python container),
or directly with:  pip install pydicom && python make_worklist.py --help
"""
import argparse
import datetime as dt
import pathlib

from pydicom.dataset import Dataset, FileMetaDataset
from pydicom.sequence import Sequence
from pydicom.uid import ExplicitVRLittleEndian, generate_uid


def build(args) -> Dataset:
    now = dt.datetime.now()
    date = args.date or now.strftime("%Y%m%d")
    time = args.time or now.strftime("%H%M%S")

    ds = Dataset()
    ds.SpecificCharacterSet = "ISO_IR 100"
    ds.PatientName = args.patient_name
    ds.PatientID = args.patient_id
    ds.PatientBirthDate = args.birth_date
    ds.PatientSex = args.sex
    ds.AccessionNumber = args.accession
    ds.ReferringPhysicianName = args.referring
    ds.StudyInstanceUID = generate_uid()
    ds.RequestedProcedureID = args.accession
    ds.RequestedProcedureDescription = args.description

    sps = Dataset()
    sps.Modality = args.modality
    sps.ScheduledStationAETitle = args.station_aet
    sps.ScheduledProcedureStepStartDate = date
    sps.ScheduledProcedureStepStartTime = time
    sps.ScheduledPerformingPhysicianName = args.performing
    sps.ScheduledProcedureStepDescription = args.description
    sps.ScheduledProcedureStepID = args.accession
    ds.ScheduledProcedureStepSequence = Sequence([sps])

    meta = FileMetaDataset()
    meta.MediaStorageSOPClassUID = "1.2.276.0.7230010.3.1.0.1"  # DCMTK worklist
    meta.MediaStorageSOPInstanceUID = generate_uid()
    meta.TransferSyntaxUID = ExplicitVRLittleEndian
    ds.file_meta = meta
    return ds


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out-dir", default="/worklists")
    p.add_argument("--patient-name", default="DOE^JANE")
    p.add_argument("--patient-id", default="P0001")
    p.add_argument("--birth-date", default="19800101")
    p.add_argument("--sex", default="F", choices=["M", "F", "O"])
    p.add_argument("--accession", default=dt.datetime.now().strftime("ACC%y%m%d%H%M%S"),
                   help="max 16 characters (DICOM SH)")
    p.add_argument("--modality", default="CT")
    p.add_argument("--station-aet", default="MODSIM",
                   help="AE title of the scanner that should see this order")
    p.add_argument("--description", default="CT CHEST WITHOUT CONTRAST")
    p.add_argument("--referring", default="SMITH^JOHN")
    p.add_argument("--performing", default="")
    p.add_argument("--date", help="YYYYMMDD, default today")
    p.add_argument("--time", help="HHMMSS, default now")
    args = p.parse_args()

    ds = build(args)
    out = pathlib.Path(args.out_dir) / f"{args.accession}.wl"
    out.parent.mkdir(parents=True, exist_ok=True)
    ds.save_as(out, enforce_file_format=True)
    print(f"Created {out}  ({args.patient_name}, {args.modality}, AET {args.station_aet})")


if __name__ == "__main__":
    main()
