import pandas as pd

SRC = r"C:\Users\Alex\Desktop\DJ26\datajam2026\data\processed"
OUT = r"C:\Users\Alex\Desktop\vancouver-str-dashboard\data"

units = pd.read_csv(SRC + r"\unit_economics.csv")
units_cols = ["id","local_area","segment","bedrooms","latitude","longitude","adr_2027",
                "nights","rev_str","mtr_rent","rev_hybrid","price","capital",
                "vacancy_taxes","noi_str","noi_hybrid","yield_str","yield_hybrid"]
units = units[units_cols]
units["bedrooms"] = units["bedrooms"].astype("Int64")
print(units.shape)
units.to_csv(OUT + r"\units.csv", index=False)

comparables = pd.read_csv(SRC + r"\comparables.csv")
comparables_cols = ["id","local_area","segment","room_type","property_type",
                    "bedrooms","accommodates","latitude","longitude", "price_num",
                    "availability_365","estimated_occupancy_l365d","review_scores_rating",
                    "lic_cat"]
comparables = comparables[comparables_cols]
comparables["bedrooms"] = comparables["bedrooms"].astype("Int64")
print(comparables.shape)
comparables.to_csv(OUT + r"\comparables.csv", index=False)
