package structure;

import javax.swing.JLabel;

import java.beans.PropertyChangeEvent;
import java.beans.PropertyChangeListener;
import java.util.ArrayList;
import javax.swing.JTextField;
import javax.swing.JComponent;
import javax.swing.JButton;

import java.awt.Component;
import java.awt.Container;
import java.awt.Dimension;
import java.awt.LayoutManager;

public class Section extends JComponent{

    JTextField title;
    int numero;

    ArrayList< Ligne > lignes;
    ArrayList< JLabel > entete;

    boolean section_reguliere;

    JLabel sous_total;

    static float[] repartition_de_la_largeur = { 0.05f, 0.4f, 0.2f, 0.1f, 0.25f };
    static float[] repatition_de_larguer_main_doeuvre = { 0.05f, 0.35f, 0.15f, 0.1f, 0.1f, 0.25f };

    public Section( boolean section_reguliere ){

        title = new JTextField();
        this.add( title );

        sous_total = new JLabel();
        this.add( sous_total );

        sous_total.addPropertyChangeListener( new PropertyChangeListener() {

            @Override public void propertyChange( PropertyChangeEvent event ){

                if( event.getPropertyName().equals( "sous_total" ) ){

                    String sous_total_en_texte = Integer.toString( (Integer )event.getNewValue() );
                    sous_total.setText( sous_total_en_texte );

                }

            }

        });

        this.section_reguliere = section_reguliere;

        lignes = new ArrayList();
        entete = new ArrayList();

        if( !section_reguliere ){

            entete.add( new JLabel( "N" ) );
            entete.add( new JLabel( "Prestation" ) );
            entete.add( new JLabel( "Prix Jour" ) );
            entete.add( new JLabel( "Jours" ) );
            entete.add( new JLabel( "Personness" ) );
            entete.add( new JLabel( "Montant HT" ) );

        }
        else{

            entete.add( new JLabel( "N" ) );
            entete.add( new JLabel( "Article" ) );
            entete.add( new JLabel( "PU HT" ) );
            entete.add( new JLabel( "Qte" ) );
            entete.add( new JLabel( "Montant HT" ) );


        }
        for( JComponent element_d_entete: entete )
            add( element_d_entete );

        sous_total.putClientProperty( "sous_total", 0 );

        this.setLayout( new AgenceurSection() );

    }

    public void ajouter_une_ligne(){

        Ligne nouvelle_ligne = new Ligne( section_reguliere );

        nouvelle_ligne.addPropertyChangeListener( new PropertyChangeListener() {

            @Override
            public void propertyChange( PropertyChangeEvent event ){

                if( event.getPropertyName().equals( "montant_hors_taxe" ) ){


                    int nouveau_total = 0;
                    for( Ligne ligne: lignes ){

                        nouveau_total += ( Integer )ligne.getClientProperty( "montant_hors_taxe" );

                    }

                    sous_total.putClientProperty( "sous_total", nouveau_total );

                }

            }

        } );

        lignes.add( nouvelle_ligne );
        add( nouvelle_ligne );

    }

}


class AgenceurSection implements LayoutManager{

    @Override public void addLayoutComponent( String associated_string, Component target ){}
    @Override public void removeLayoutComponent( Component target ){}
    @Override public Dimension preferredLayoutSize( Container parent ){ return minimumLayoutSize( parent ); }

    @Override public Dimension minimumLayoutSize( Container parent ){

        Section section = ( Section )parent;

        int hauteur_minimale = 0;
        for( Ligne ligne: section.lignes ){
            hauteur_minimale += (int)ligne.getMinimumSize().height;
        }

        hauteur_minimale += section.title.getMinimumSize().getHeight();
        hauteur_minimale += 10;
        hauteur_minimale += section.sous_total.getMinimumSize().getHeight();
        hauteur_minimale += 10;

        hauteur_minimale += section.entete.getFirst().getMinimumSize().getHeight();

        return new Dimension( 300, hauteur_minimale );
    }

    @Override public void layoutContainer( Container parent ){

        Section section = ( Section )parent;

        int y = 0;
        section.title.setBounds( (int)( section.getSize().getWidth() / 2 - 200 / 2 ), y, 200, (int)section.title.getMinimumSize().getHeight() );
        y += section.title.getSize().getHeight() + 10;

        int position = 0;

        float[] repartition_de_largeur;
        if( !section.section_reguliere )
            repartition_de_largeur = Section.repatition_de_larguer_main_doeuvre;
        else
            repartition_de_largeur = Section.repartition_de_la_largeur;

        for( int composant = 0; composant < section.entete.size(); composant++ ){

            section.entete.get( composant ).setBounds( position, y, (int)( section.getSize().getWidth() * repartition_de_largeur[ composant ] ), (int)section.entete.getFirst().getMinimumSize().getHeight() );
            position += (int)( section.getSize().getWidth() * repartition_de_largeur[ composant ] );

        }

        y += (int)section.entete.getFirst().getMinimumSize().getHeight();

        for( Ligne ligne: section.lignes ){

            ligne.setBounds( 0, y, (int)section.getSize().getWidth(), (int)ligne.getMinimumSize().getHeight() );
            y += ligne.getMinimumSize().height;

        }
        y += 10;

        section.sous_total.setBounds( (int)( section.getSize().getWidth() - section.sous_total.getMinimumSize().getWidth() ), y, (int)section.sous_total.getMinimumSize().getWidth(), (int)section.sous_total.getMinimumSize().getHeight() );


    }


}
