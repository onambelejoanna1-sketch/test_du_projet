package test;

import java.lang.System;
import composant.TotalLabel;

public class ecriture{

    public static void main(){

        long[] nombres = { 21, 71, 80, 81, 91, 180, 200, 201, 80_000, 180_000, 200_000, 1_988_000, 2_000_000, 5_594_500, 1_189_897_676 };
        System.out.printf( "Ecricure en lettres des nombre de CT-02: \n" );

        for( int nombre = 0; nombre < nombres.length; nombre++ )
            System.out.printf( "%d : %s\n", nombres[ nombre ], TotalLabel.ecrire_en_lettre( nombres[ nombre ] ) );


    }

}
