import pyarrow.dataset as ds, pyarrow.compute as pc, pyarrow.fs as fs, pyarrow.parquet as pq, time, sys
S = fs.S3FileSystem(anonymous=True, region='us-west-2')
R = 'overturemaps-us-west-2/release/2026-12-16.0'
x0, y0, x1, y1 = -3.7225, 40.4040, -3.6750, 40.4260     # del Palacio al Retiro, de Atocha a la Gran Vía
for tema, tipo in [('buildings', 'building'), ('transportation', 'segment'), ('base', 'land_use'), ('base', 'water'), ('places', 'place'), ('buildings', 'building_part')]:
    t = time.time(); d = ds.dataset(f'{R}/theme={tema}/type={tipo}/', filesystem=S, format='parquet')
    f = (pc.field('bbox', 'xmin') < x1) & (pc.field('bbox', 'xmax') > x0) & (pc.field('bbox', 'ymin') < y1) & (pc.field('bbox', 'ymax') > y0)
    T = d.to_table(filter=f); pq.write_table(T, f'/tmp/mad/{tipo}.parquet'); print(tipo, T.num_rows, T.column_names[:30], round(time.time()-t), flush=True)
