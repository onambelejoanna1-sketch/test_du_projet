package composant;

import java.text.DecimalFormat;
import java.text.DecimalFormatSymbols;
import java.util.Locale;

import javax.swing.JLabel;

public class TotalLabel{

    public JLabel total_en_chiffres;
    public JLabel total_en_lettres;

    public TotalLabel() {

        this.total_en_chiffres = new JLabel();
        this.total_en_lettres = new JLabel();
        setValue( 0L );
    }

    public void setValue(long valeur) {

        DecimalFormatSymbols symbols = new DecimalFormatSymbols(Locale.FRANCE);
        symbols.setGroupingSeparator(' ');
        DecimalFormat formatter = new DecimalFormat("#,##0", symbols);

        total_en_chiffres.setText(formatter.format(valeur));
        total_en_lettres.setText(ecrire_en_lettre(valeur).trim());

    }
    static public String ecrire_en_lettre( long valeur ){

        if( valeur <= 0 )
            return "";

        if( valeur > 999_999_999_999_999L )
            return "";

        //Cet alogrithme genere progressive les mots de la representation en lettres du nombre en lisant le nombre de la plus grand puissance vers la plus petite

        //Cet algorithme se base sur les regles d'ecriture des nombres en lettres enonce sur l'article Wikipedia: https://fr.wikipedia.org/wiki/Nombres_en_fran%C3%A7ais qui coincide avec la contrainte CT-02( a l'exception des regles pour 80 )

        StringBuilder resultat = new StringBuilder();

        String[] chiffres = { "un", "deux", "trois", "quatre", "cinq", "six", "sept", "huit", "neuf" };
        String[] dizaines = { "dix", "vingt", "trente", "quarante", "cinquante", "soixante", "soixante", "quatre-vingt", "" };
        String[] dixs = { "dix", "onze", "douze", "treize", "quatorze", "quinze", "seize", "dix-sept", "dix-huit", "dix-neuf" };
        String[] puissances_de_mille = { "mille", "million", "milliard" };

        int rang_dans_la_centaine = 3;

        int centaine = 0;
        int puissance_de_dix = 11;//L'algorithme lit le nombre de la puissance de dix la plus grande a la plus petite en divisant la valeur d'entree par 10^puissance_de_dix. Cette variable limite l'intervale de nombres qui peut etre convertit en chiffre aux nombres inferieurs ou egale a 999 999 999 999 ce qui nous semble etre une limite raisonable

        while( puissance_de_dix >= 0 ){

            long chiffre = valeur / Math.powExact( 10L, puissance_de_dix );
            valeur -= chiffre * Math.powExact( 10L, puissance_de_dix );

            if( chiffre > 0 ){

                if( rang_dans_la_centaine == 3 ){

                    if( chiffre > 1 )
                        resultat.append( chiffres[ ( int )chiffre - 1 ] + " " );

                    resultat.append( "cent" );
                    resultat.append( " " );

                    centaine += chiffre * 100;

                }
                else if( rang_dans_la_centaine == 2 ){

                    if( chiffre == 1 ){

                        int le_dix_en_question = (int)( valeur / Math.powExact( 10L, puissance_de_dix - 1 ) );
                        resultat.append( dixs[ le_dix_en_question ] );
                        resultat.append( " " );

                        centaine += le_dix_en_question + 10;

                        puissance_de_dix -= 1;
                        valeur -= le_dix_en_question * Math.powExact( 10L, puissance_de_dix );


                        rang_dans_la_centaine -= 1;

                    }
                    else if( chiffre == 7 ){

                        int unite = ( int )( valeur / Math.powExact( 10L, puissance_de_dix - 1 ) );
                        if( unite > 1 )
                            resultat.append( "soixante" + "-" + dixs[ unite ] );
                        else
                            resultat.append( "soixante et onze" );

                        resultat.append( " " );

                        centaine += unite + 70;

                        puissance_de_dix -= 1;
                        valeur -= unite * Math.powExact( 10L, puissance_de_dix );

                        rang_dans_la_centaine -= 1;

                    }
                    else if( chiffre == 9 ){

                        int unite = ( int )( valeur / Math.powExact( 10L, puissance_de_dix - 1 ) );
                        if( unite > 1 )
                            resultat.append( "quatre-vingt" + "-" + dixs[ unite ] );
                        else
                            resultat.append( "quatre-vingt et onze" );
                        resultat.append( " " );

                        centaine += unite + 90;

                        puissance_de_dix -= 1;
                        valeur -= unite * Math.powExact( 10L,  puissance_de_dix );

                        rang_dans_la_centaine -= 1;

                    }
                    else{

                        resultat.append( dizaines[ (int)chiffre - 1 ] );
                        resultat.append( " " );

                        centaine += chiffre * 10;

                    }


                }
                else{

                    if( centaine > 0 && centaine % 100 > 0 ){

                        if( chiffre > 1 )
                            resultat.setCharAt( resultat.length() - 1, '-' );
                        else
                            resultat.append( "et " );

                    }

                    if( chiffre > 1 )
                        resultat.append( chiffres[ ( int )chiffre - 1 ] + " " );
                    else{

                        if( puissance_de_dix == 0 )
                            resultat.append( "un" + " " );

                    }

                    centaine += ( int )chiffre;

                }


            }

            puissance_de_dix -= 1;
            rang_dans_la_centaine -= 1;

            if( puissance_de_dix % 3 == 2 || puissance_de_dix == -1 ){

                if( centaine > 0 ){

                    if( ( puissance_de_dix + 1 ) / 3 > 0 ){

                        String puissance_de_mille = puissances_de_mille[ ( puissance_de_dix + 1 ) / 3 - 1 ];

                        if( centaine == 1 && ( puissance_de_dix + 1 ) / 3 - 1 > 0 )
                            resultat.append( "un " );

                        resultat.append( puissance_de_mille );

                        if( ( puissance_de_dix + 1 ) / 3 > 1 ){

                            if( centaine > 1 )
                                resultat.append( "s" );

                        }
                        resultat.append( " " );

                    }
                    else{

                        if( centaine % 100 == 80 ){

                            resultat.setCharAt( resultat.length() - 1, 's' );
                            resultat.append( " " );

                        }
                        else if( centaine % 100 == 0 ){

                            if( centaine > 100 ){
                                resultat.setCharAt( resultat.length() - 1, 's' );
                                resultat.append( " " );
                            }
                        }

                    }

                }

                centaine = 0;
                rang_dans_la_centaine = 3;

            }


        }

        return resultat.toString();

    }

}
