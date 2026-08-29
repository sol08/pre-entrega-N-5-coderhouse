--La primer CTE corresponde a ventas_mensuales
--aca se agrupan las ventas por mes y por categoría de producto, sumando el monto total vendido para ese mes/categoría

with ventas_mensuales as (
    SELECT
        DATE_TRUNC('month', v.fecha) AS mes_venta
       , c.nombre AS categoria
       , SUM (coalesce (v.cantidad,0) * coalesce(p.precio,0)) as ingresos_totales
    from negocio_core.ventas AS v
    join negocio_core.productos  p ON p.id = v.producto_id
    join negocio_core.categorias c ON c.id = p.categoria_id
    group by 
        DATE_TRUNC('month', v.fecha),
        c.nombre
    order by mes_venta asc
),

--La segunda CTE corresponde a metricas_ventana
--toma la base mes/categoría y le agrega 2 Window Functions:
--ranking_mes (rankea segun la categoria que tuvo mas ventas en el mes)
--acumulado_categoria (va sumando el historico de ventas para esa categoria)

metricas_ventana as (

    SELECT
        mes_venta
      , categoria
      , ingresos_totales
      , rank() over ( partition by  mes_venta
            ORDER BY ingresos_totales DESC) AS ranking_mes
      , SUM(ingresos_totales) OVER (
            PARTITION BY categoria
            ORDER BY mes_venta) AS acumulado_categoria
    FROM ventas_mensuales
)

--SELECT final
--junto a las columnas ya calculadas, y le agrego una comparación entre
-- los ingresos totales del mes y su promedio de esa misma categoria
--el CASE WHEN devuelve si el mes fue 'Exitoso' o 'Bajo el promedio' en base a la condicion que se coloco

SELECT
      to_char (mv.mes_venta, 'Month') as mes_venta  
    , mv.categoria
    , mv.ingresos_totales
    , mv.ranking_mes
    , mv.acumulado_categoria
    , CASE
        WHEN mv.ingresos_totales >= AVG(mv.ingresos_totales) OVER ( PARTITION BY mv.categoria)then 'Exitoso'
        ELSE 'Bajo el promedio'
    end as comparativa_vs_promedio
FROM metricas_ventana  mv
ORDER BY
      mv.mes_venta
    , mv.ranking_mes
;
